// Exercise the NextN stores and request routing offline, including a simulated process restart.
import test from 'node:test'
import assert from 'node:assert/strict'
import fs from 'node:fs'
import path from 'node:path'
import { createRequire } from 'node:module'
import { fileURLToPath } from 'node:url'
import { createHash, randomUUID } from 'node:crypto'

const require = createRequire(import.meta.url)
const ts = require('/Applications/DevEco-Studio.app/Contents/tools/hvigor/hvigor/node_modules/typescript')
const root = fileURLToPath(new URL('../shared/src/main/ets/', import.meta.url))
const hash = value => createHash('sha256').update(value).digest('hex')
const compiled = new Map()

function start(stores, onFlush = () => {}, requestText = undefined) {
  const state = {}
  const modules = new Map()
  function store(_ctx, id) {
    const name = typeof id === 'string' ? id : id.name
    if (!stores.has(name)) stores.set(name, new Map())
    const data = stores.get(name)
    return {
      hasSync: k => data.has(k), getSync: (k, fallback) => data.get(k) ?? fallback,
      putSync: (k, v) => data.set(k, v), deleteSync: k => data.delete(k),
      flushSync() { onFlush(name, data) }, async flush() { onFlush(name, data) },
    }
  }
  const mocks = {
    '@kit.ArkData': { preferences: { getPreferences: store, getPreferencesSync: store } },
    '@kit.ArkTS': { util: { generateRandomUUID: () => randomUUID(), TextEncoder: class {
      encodeInto(s) { return new TextEncoder().encode(s) }
    } } },
    'network/AxiosHttpClient': { AxiosHttpClient: { requestText } },
    'state/MangaRenderingServiceState': {},
    'services/MangaRenderingServiceSecretStore': {},
    'utils/Sha256': { sha256Hex: hash },
    'state/LlmSourceProfilesState': { connectLlmSourceProfiles: () => state },
    'services/CommentTranslationService': { CommentTranslationService: { targetLanguage: () => 'ja' } },
  }
  function load(id) {
    if (mocks[id]) return mocks[id]
    if (id.startsWith('@kit.')) return {}
    if (!compiled.has(id)) {
      const source = fs.readFileSync(path.join(root, id + '.ets'), 'utf8')
      compiled.set(id, ts.transpileModule(source, { compilerOptions: {
        target: ts.ScriptTarget.ES2020, module: ts.ModuleKind.CommonJS,
      } }).outputText)
    }
    if (!modules.has(id)) {
      const exports = {}
      modules.set(id, exports)
      new Function('exports', 'require', compiled.get(id))(exports, name =>
        load(name.startsWith('.') ? path.join(path.dirname(id), name) : name))
    }
    return modules.get(id)
  }
  // Run the production vault queue, codecs and Preferences writes. Only the device
  // cryptography is substituted, preserving the base64 size of the sealed payload.
  const { LlmSourceSecretVault: vault } = load('services/LlmSourceSecretVault')
  vault.apiKeyIdentityHash = hash
  vault.encrypt = async text => ({ version: 1, nonce: 'fixture', ciphertext: Buffer.from(text).toString('base64') })
  vault.decryptWithExistingKey = async envelope => Buffer.from(envelope.ciphertext, 'base64').toString()
  return {
    load, vault, mocks, repo: load('storage/LlmSourceProfileRepository').LlmSourceProfileRepository,
    resolver: load('services/LlmSourceRuntimeResolver').LlmSourceRuntimeResolver,
  }
}

test('NextN legacy bindings, selected protocol after restart, disabled models and credential replacement', async () => {
  const legacy = { schemaVersion: 1, sourceProfileId: 'old', displayName: 'Old', sourceRevision: 3,
    sourceType: 'openai_compatible', baseUrl: 'https://example.invalid/gateway',
    createdAt: 1, updatedAt: 2, accountIdentityHash: hash('fixture-one'),
    capabilities: { responses: true, chatCompletions: true, imageInput: true, imageOutput: false,
      modelCatalog: true, usage: false } }
  const data = new Map(Object.entries({ profiles: JSON.stringify([legacy]),
    comment_source: 'old', comment_model: 'm', manga_source: 'old', manga_model: 'm',
    manga_reasoning_effort: 'high' }))
  const stores = new Map([['nextn_llm_sources', data]])
  const a = start(stores)
  await a.vault.saveApiKey({}, 'old', 'fixture-one')
  await a.repo.restore({})
  const before = await a.resolver.resolveManga({})
  assert.equal(before.baseUrl, 'https://example.invalid/gateway/v1')
  assert.equal(before.reasoningEffort, 'high')
  const routes = a.load('model/LlmModelRoutes').LlmModelRoutes
  routes.observe(routes.scope(before.profile), [{ id: 'm', endpoints: ['/chat/completions'] }])
  await a.repo.saveBinding({}, a.repo.currentBinding('comment_translation'), before.profile)
  const b = start(stores)
  await b.repo.restore({})
  assert.equal((await b.resolver.resolveComment({})).generationApi, 'chat')
  const saved = await b.repo.upsert({}, before.profile, 'fixture-two', 2)
  assert.ok(saved.sourceRevision > 3)
  assert.equal((await b.resolver.resolveComment({})).generationApi, 'responses')
  assert.equal(data.get('profiles').includes('fixture-'), false)
  await assert.rejects(b.repo.upsert({}, before.profile, 'stale', 2), /conflict/)
  assert.equal(await b.vault.readApiKey({}, 'old'), 'fixture-two')
  saved.disabledModelIds = ['m']
  await b.repo.upsert({}, saved)
  await assert.rejects(b.resolver.resolveComment({}))
  await assert.rejects(b.resolver.resolveManga({}))
})

test('old sidecar, web account and Koharu stay separate through configuration switches and backup', async () => {
  const legacy = new Map([['base_url', 'https://old.invalid'], ['enabled', true]])
  const stores = new Map([['nextn_manga_rendering_service', legacy]])
  const { load, repo } = start(stores)
  await repo.restore({})
  const configs = load('settings/ComicTranslationConfigurations').ComicTranslationConfigurations
  const visual = load('settings/ComicVisualProviderSettings').ComicVisualProviderSettings
  const { MangaTranslatorUiAccount, MangaTranslatorUiAccountStore } = load('settings/MangaTranslatorUiAccountStore')
  const { BackupSecretDenylist } = load('backup/BackupSecretDenylist')
  const settings = await visual.load({})
  assert.equal(settings.targetLanguage, 'ja')
  assert.equal(settings.route, 'self_hosted')
  settings.route = 'local'
  await visual.save({}, settings)
  assert.equal((await visual.load({})).route, 'local')
  settings.route = 'self_hosted'
  await visual.save({}, settings)
  await visual.saveKoharuToken({}, 'fixture-koharu')
  await MangaTranslatorUiAccountStore.save({}, MangaTranslatorUiAccount.account('user', 'fixture-web'))
  const first = await configs.load({})
  await configs.create({}, 'second')
  await visual.saveKoharuToken({}, 'fixture-other')
  await configs.switchTo({}, first.activeId)
  assert.equal((await visual.load({})).route, 'self_hosted')
  assert.equal(await visual.readKoharuToken({}), 'fixture-koharu')
  assert.equal((await MangaTranslatorUiAccountStore.read({})).password, 'fixture-web')
  assert.equal(legacy.get('base_url'), 'https://old.invalid')
  for (const [key, value] of stores.get('nextn_comic_visual_provider')) {
    if (String(value).includes('fixture-')) assert.ok(BackupSecretDenylist.isSecret('nextn_comic_visual_provider.' + key))
  }
})

test('a late OAuth refresh cannot restore a signed-out provider', async () => {
  const { load } = start(new Map())
  const { LlmSourceSecretStore: secrets } = load('services/LlmSourceSecretStore')
  const tokens = new (load('model/ComicTranslationProvider').CodexOAuthTokenSet)()
  tokens.accessToken = 'fixture'
  tokens.refreshToken = 'previous'
  await secrets.saveCodexTokens({}, 'a', tokens)
  assert.equal((await secrets.readCodexTokens({}, 'a')).accessToken, 'fixture')
  await secrets.saveCodexTokens({}, 'a', null)
  tokens.refreshToken = 'replacement'
  await assert.rejects(secrets.saveCodexTokens({}, 'a', tokens, 'previous'), /credentials changed/)
  assert.equal(await secrets.readCodexTokens({}, 'a'), null)
})

test('comment and title requests use the selected wire format without following redirects', async () => {
  const sent = []
  const { load } = start(new Map(), undefined, async (url, method, headers, body, ...options) => {
    sent.push({ url, body: JSON.parse(body), redirects: options.at(-1) })
    const reply = url.endsWith('/responses')
      ? { status: 'completed', output: [{ type: 'message', role: 'assistant',
        content: [{ type: 'output_text', text: 'translated' }] }] }
      : { choices: [{ finish_reason: 'stop', message: { content: 'translated' } }] }
    return { statusCode: 200, body: JSON.stringify(reply) }
  })
  const { OpenAiChatCompletionsClient: client, OpenAiChatCompletionsConfig: Config } =
    load('services/OpenAiChatCompletionsClient')
  const config = Object.assign(new Config(), { modelId: 'm', baseUrl: 'https://example.invalid/api' })
  for (const api of ['responses', 'chat']) {
    config.generationApi = api
    assert.equal(await client.requestText('instructions', 'sample', config, {}), 'translated')
  }
  assert.deepEqual(sent.map(item => item.url),
    ['https://example.invalid/api/responses', 'https://example.invalid/api/chat/completions'])
  assert.deepEqual(sent.map(item => item.redirects), [0, 0])
  assert.equal(sent[0].body.input[0].content[0].text, 'sample')
  assert.equal(sent[1].body.messages.at(-1).content, 'sample')
})

test('corrupt configuration secrets block migration and switching without erasing live data', async () => {
  const stores = new Map()
  let failSwitch = false
  const { load, repo } = start(stores, (name, data) => {
    if (failSwitch && name === 'nextn_comic_visual_provider' && data.get('active_configuration_id') === 'default') {
      failSwitch = false
      throw new Error('interrupted')
    }
  })
  await repo.restore({})
  const configs = load('settings/ComicTranslationConfigurations').ComicTranslationConfigurations
  const visual = load('settings/ComicVisualProviderSettings').ComicVisualProviderSettings
  await visual.saveKoharuToken({}, 'fixture-original')
  const store = stores.get('nextn_comic_visual_provider')
  store.set('configuration_secrets', '{')
  const before = new Map(store)
  await assert.rejects(configs.load({}))
  assert.deepEqual(store, before)
  store.delete('configuration_secrets')
  const first = await configs.load({})
  await configs.create({}, 'second')
  await visual.saveKoharuToken({}, 'fixture-live')
  const saved = store.get('configuration_secrets')
  for (const raw of ['', '{', '[]', '{"default":null}', '{"default":{"koharuToken":1}}', ' '.repeat(262144) + '{}']) {
    store.set('configuration_secrets', raw)
    const previous = new Map(store)
    await assert.rejects(configs.switchTo({}, first.activeId))
    assert.deepEqual(store, previous)
  }
  store.set('configuration_secrets', saved)
  await visual.saveKoharuToken({}, 'x'.repeat(262144))
  await assert.rejects(configs.switchTo({}, first.activeId), /too large/)
  assert.equal(store.get('configuration_secrets'), saved)
  assert.equal((await visual.readKoharuToken({})).length, 262144)
  await visual.saveKoharuToken({}, 'fixture-live')
  failSwitch = true
  await assert.rejects(configs.switchTo({}, first.activeId), /interrupted/)
  assert.equal(await visual.readKoharuToken({}), 'fixture-live')
  assert.notEqual((await configs.load({})).activeId, first.activeId)
  await configs.switchTo({}, first.activeId)
  assert.equal(await visual.readKoharuToken({}), 'fixture-original')
})

test('a failed vault flush leaves the saved provider and credentials usable after restart', async () => {
  const stores = new Map()
  let interrupt = false, cut
  const a = start(stores, (name, data) => {
    if (!interrupt) return
    if (name === 'nextn_llm_sources') cut = structuredClone(stores)
    if (name === 'nextn_llm_secrets' && !data.has('pending_profiles_v1')) {
      interrupt = false
      throw new Error('interrupted')
    }
  })
  await a.repo.restore({})
  const { LlmSourceProfile } = a.load('model/LlmSourceProfile')
  const p = Object.assign(new LlmSourceProfile(), { sourceProfileId: 'one', displayName: 'fixture',
    baseUrl: 'https://example.invalid' })
  p.capabilities.chatCompletions = true
  const saved = await a.repo.upsert({}, p, 'original', null)
  const codex = Object.assign(saved.copy(), { sourceType: 'codex_oauth_experimental', baseUrl: '', accountIdentityHash: '' })
  for (const write of [() => a.repo.upsert({}, saved, 'replacement', saved.updatedAt),
    () => a.repo.upsert({}, codex, '', saved.updatedAt),
    () => a.repo.remove({}, 'one', saved.updatedAt)]) {
    interrupt = true
    await assert.rejects(write(), /interrupted/)
    assert.equal(a.repo.currentProfiles()[0].updatedAt, saved.updatedAt)
    // Test both the caught failure and a restart from the point between durable writes.
    for (const snapshot of [stores, cut]) {
      const b = start(snapshot)
      await b.repo.restore({})
      assert.equal(b.repo.currentProfiles()[0].updatedAt, saved.updatedAt)
      assert.equal(await b.vault.readApiKey({}, 'one'), 'original')
      assert.equal(await b.vault.readOAuth({}, 'one'), '')
    }
  }
  await a.repo.remove({}, 'one', saved.updatedAt)
  assert.equal(await a.vault.readApiKey({}, 'one'), '')
  assert.deepEqual(a.repo.currentProfiles(), [])
})

test('backup rejects oversized final UTF-8 output including base64 expansion of valid vault records', async () => {
  const { vault, load, mocks } = start(new Map())
  const { MAX_BACKUP_BYTES: limit } = load('backup/BackupTypes')
  let text = ''
  for (const id of ['services/NhAccountProfileService', 'model/NhAccountProfile', 'settings/AccountListSettings',
    'storage/AccountSessionRepository', 'sync/SyncScheduler', 'services/NhLocalUserTagService']) mocks[id] = {}
  mocks['services/NhAccountSessionService'] = { NhAccountSessionService: {
    exportSealedForBackup: () => null, exportAllSealedForBackup: () => '[]',
  } }
  mocks['storage/AccountProfileRepository'] = { AccountProfileRepository: { exportForBackup: () => [] } }
  mocks['storage/PageBookmarkRepository'] = {}
  mocks['settings/ReaderLayoutPresets'] = {}
  mocks['state/ReaderDisplayState'] = { connectReaderDisplay: () => ({ finishWrites: async () => {} }) }
  mocks['backup/BackupPreferencesAdapter'] = { BackupPreferencesAdapter: {
    exportPortablePreferences: () => ({ text }), exportSecrets: () => ({}), count: obj => Object.keys(obj).length,
  } }
  mocks['backup/BackupLocalDataAdapter'] = { BackupLocalDataAdapter: { exportSection: () => ({
    readProgress: [], viewedHistory: [], searchHistory: [], quickSearches: [], localBlock: { rules: [] }, settingsTables: {},
  }) } }
  mocks['backup/BackupChecksum'] = { BackupChecksum: { signEnvelope: envelope => envelope } }
  // Match the length of AES-GCM ciphertext plus the 16-byte tag, without platform crypto.
  mocks['backup/BackupCrypto'] = { BackupCrypto: { seal: payload => ({
    cipherMeta: {}, ciphertext: Buffer.alloc(Buffer.byteLength(payload) + 16).toString('base64'),
  }) } }
  const { BackupService } = load('backup/BackupService')
  const serialize = includeSecrets => BackupService.serializeBackup({}, { appVersion: '1', appVersionCode: 1 }, { includeSecrets })
  const { LlmSourceSecretStore: secrets } = load('services/LlmSourceSecretStore')
  const token = '\\'.repeat(125000)
  for (let i = 0; i < 8; i++) {
    await secrets.saveCodexTokens({}, 'fixture-' + i, { accessToken: token, refreshToken: token,
      idToken: '', accountId: '', expiresAt: 0, lastRefreshAt: 0 })
  }
  assert.equal(Object.keys(await vault.exportPlaintextForBackup({})).length, 8)
  await assert.rejects(serialize(true), /too large/)
  text = '字' + 'x'.repeat(limit - Buffer.byteLength(await serialize(false)) - 3)
  assert.equal(Buffer.byteLength(await serialize(false)), limit)
  text += 'x'
  await assert.rejects(serialize(false), /too large/)
})
