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

function start(stores, keys = new Map(), requestText = undefined) {
  const state = {}
  const modules = new Map()
  function store(_ctx, id) {
    const name = typeof id === 'string' ? id : id.name
    if (!stores.has(name)) stores.set(name, new Map())
    const data = stores.get(name)
    return {
      getSync: (k, fallback) => data.get(k) ?? fallback,
      putSync: (k, v) => data.set(k, v), deleteSync: k => data.delete(k),
      flushSync() {}, async flush() {},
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
    'services/LlmSourceSecretVault': { LlmSourceSecretVault: {
      readApiKey: async (_, id) => keys.get(id) ?? '',
      saveApiKey: async (_, id, k) => keys.set(id, k),
      removeApiKey: async (_, id) => keys.delete(id),
      apiKeyIdentityHash: hash, apiKeyMatchesIdentity: (k, id) => !id || hash(k) === id,
      readOAuth: async (_, id) => keys.get('oauth:' + id) ?? '',
      updateOAuth: async (_, id, update) => keys.set('oauth:' + id, update(keys.get('oauth:' + id) ?? '')),
    } },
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
  return {
    load, repo: load('storage/LlmSourceProfileRepository').LlmSourceProfileRepository,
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
  const keys = new Map([['old', 'fixture-one']])
  const a = start(stores, keys)
  await a.repo.restore({})
  const before = await a.resolver.resolveManga({})
  assert.equal(before.baseUrl, 'https://example.invalid/gateway/v1')
  assert.equal(before.reasoningEffort, 'high')
  const routes = a.load('model/LlmModelRoutes').LlmModelRoutes
  routes.observe(routes.scope(before.profile), [{ id: 'm', endpoints: ['/chat/completions'] }])
  await a.repo.saveBinding({}, a.repo.currentBinding('comment_translation'), before.profile)
  const b = start(stores, keys)
  await b.repo.restore({})
  assert.equal((await b.resolver.resolveComment({})).generationApi, 'chat')
  const saved = await b.repo.upsert({}, before.profile, 'fixture-two', 2)
  assert.ok(saved.sourceRevision > 3)
  assert.equal((await b.resolver.resolveComment({})).generationApi, 'responses')
  assert.equal(data.get('profiles').includes('fixture-'), false)
  await assert.rejects(b.repo.upsert({}, before.profile, 'stale', 2), /conflict/)
  assert.equal(keys.get('old'), 'fixture-two')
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
  const { load } = start(new Map(), new Map(), async (url, method, headers, body, ...options) => {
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
