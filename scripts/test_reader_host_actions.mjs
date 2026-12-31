import assert from 'node:assert/strict'
import vm from 'node:vm'
import { createRequire } from 'node:module'
import fs from 'node:fs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..')
const require = createRequire(import.meta.url)
export const ts = require(process.env.READER_KIT_TYPESCRIPT ||
  '/Applications/DevEco-Studio.app/Contents/tools/hvigor/hvigor/node_modules/typescript')
export const load = require('../third_party/reader-kit/tests/load-core.cjs')
export const ui = name => fs.readFileSync(path.join(root,
  'third_party/reader-kit/reader-ui/src/main/ets', name + '.ets'), 'utf8')

export function compile(source, deps = {}, globals = {}) {
  const exports = {}
  vm.runInNewContext(ts.transpileModule(source, { compilerOptions: {
    module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2020, experimentalDecorators: true,
  } }).outputText, { exports, require(name) {
    assert.ok(name in deps, name)
    return deps[name]
  }, ObservedV2: value => value, Trace() {}, Monitor: () => () => {}, console: { info() {}, warn() {} }, ...globals })
  return exports
}

// Execute the host's own component arguments and callbacks with injected platform services.
// ArkUI builders themselves need a device. Only compile the requested inputs, not the layout.
export function hostFixture(source, methods, inputs = [], globals = {}, child = 'ReaderSurface', classes = []) {
  const tree = ts.createSourceFile('host.ts', source.replaceAll('struct ', 'class '), ts.ScriptTarget.Latest, true)
  const members = [], bindings = []
  function visit(node) {
    if (ts.isMethodDeclaration(node) && methods.includes(node.name.getText())) members.push(node.getText())
    if (inputs.length && ts.isCallExpression(node) && node.expression.getText() === child) {
      const props = node.arguments[0]?.properties ?? []
      for (const prop of props) if (inputs.includes(prop.name?.text)) bindings.push(prop.getText())
    }
    ts.forEachChild(node, visit)
  }
  visit(tree)
  const declarations = tree.statements.filter(s => ts.isClassDeclaration(s) && classes.includes(s.name.text))
  const { Host } = compile(`${declarations.map(d => d.getText()).join('\n')}
    export class Host {
      ${members.join('\n')}
      inputs() { return { ${bindings.join(',')} } }
    }`, {}, globals)
  return new Host()
}

export function transitionState(source) {
  return compile(source, { '@kit.ArkUI': {}, '../model/NhGallery': { NhGalleryPage: class {} },
    '../navigation/ReadButtonMotionPose': {} }, { Color: { Transparent: 0 } })
}

if (import.meta.main ?? (process.argv[1] === fileURLToPath(import.meta.url))) await checkActions()

async function checkActions() {
  const page = fs.readFileSync(path.join(root,
    'feature/reader/src/main/ets/lab/NextNReaderLabPage.ets'), 'utf8')
  const shell = fs.readFileSync(path.join(root, 'entry/src/main/ets/pages/Index.ets'), 'utf8')

  assert.match(page, /\.bindSheet\([\s\S]*\$\$this\.readerSettingsSheetShown[\s\S]*this\.settingsSheetContent/)

  assert.match(page, /externalOpen: this\.request\.productionSources === true[\s\S]*new ReaderExternalOpen/)
  assert.match(page, /source\.work !== this\.request\.work/)
  assert.match(page, /NhGalleryExternalOpenService\.openCanonicalGallery/)
  assert.match(page, /gallery_error_external_open_unavailable/)

  assert.match(page, /preferenceSink: new ReaderPreferenceSink\([\s\S]*this\.persistRuntimePolicy\(policy, intent\)/)
  assert.match(page, /intent === 'layout'[\s\S]*applyLayout/)
  assert.match(page, /intent === 'direction'[\s\S]*applyDirection/)
  assert.match(page, /intent === 'spread_layout'[\s\S]*applySpreadLayout/)
  assert.match(page, /intent === 'first_page_alone'[\s\S]*applyFirstPageAlone/)
  assert.match(page, /this\.persistCrop\(enabled, policy\)/)
  assert.match(page, /NextNReaderRuntimePreferences\.applyCrop/)

  assert.match(page, /new NextNReaderTranslationProvider\(context, variantProvider/)
  assert.match(page, /variantPolicy: new ReaderVariantPolicy\([\s\S]*this\.variantPreference\(sourceIndex\)/)
  assert.match(page, /hostStatus:[\s\S]*translationBusyPage[\s\S]*translationErrorPage[\s\S]*new ReaderHostStatus/)
  assert.match(page, /currentTranslationTarget[\s\S]*state\.navigationRevision === navigation/)
  assert.match(page, /translationAutoEnabled && sourceIndex === this\.currentSourceIndex/)

  const settings = hostFixture(shell, [], ['hostSettingsAvailable', 'settingsSheetContent'],
    { NextNReaderBackend: { SHARED: 'shared' } }, 'NextNReaderLabPage')
  const scope = { galleryId: 42 }
  let opened
  settings.ReaderSettingsSheet = (...args) => { opened = args }
  const { hostSettingsAvailable, settingsSheetContent } = settings.inputs()
  const core = load('ReaderSession')
  const { ReaderUnitKey, ReaderUnit, ReaderPage, ReaderAsset } = core
  const { ReaderPagedSession } = load('ReaderPagedSession')
  const { ReaderProcessingPolicy } = load('ReaderProcessingCoordinator')
  const action = compile(ui('ReaderHostAction'))
  const host = hostFixture(page, ['openHostSettings', 'closeHostSettings', 'hostRouteActive',
    'hostActions', 'translationActions', 'handleHostAction', 'handleTranslationAction', 'currentTranslationTarget',
    'openManualCrop', 'manualCropMode', 'syncPreloadDepth', 'readerPreloadDepth',
    'toggleTranslationAuto', 'processingPreference', 'preloadAllowed', 'handleVariantSelection', 'pageIncluded', 'includePage', 'excludePage'],
    ['hostSettings', 'active', 'hostActions', 'variantPolicy', 'preloadDepth', 'temporaryVariantActive'], {
      ...load('ReaderDisplayMap'), NhReaderMode: { PAGED_VERTICAL: 'vertical' }, isNhReaderContinuousMode: () => false,
      ...action, ...core, ...compile(ui('ReaderHostSettings')),
      ...compile(ui('ReaderHostActions'), { './ReaderHostAction': action }),
      ...compile(ui('ReaderVariantPolicy'), { '@reader-kit/core': core }),
      ReaderPagedSession, AppStrings: { get: key => key },
    }, 'ReaderSurface', ['NextNHostActions', 'NextNBookmarkSession'])
  Object.assign(host, {
    hostSettingsAvailable, request: { productionSources: true }, readerDisplay: { closePreview() {} },
    manualCropTarget: null, readerPresentation: { preloadWifiOnly: false },
    embedded: true, externalRouteActive: true, labVisibility: { foreground: true },
    translationAutoEnabled: false, translationPreferenceRevision: 0,
    currentSourceIndex: 0, translationBusyPage: -1, translationHiddenPages: [],
    translationFrame: () => null, translationIdentity: () => 'model', enhancementEnabled: () => false,
    superResolutionIdentity: () => '', translationConfiguration: p => ({ identity: () => 'model-' + p.sourceIndex }),
    superResolutionConfiguration: () => ({ enabled: false }),
  })
  assert.equal(host.inputs().active, true)
  host.inputs().hostSettings.request()
  assert.equal(host.inputs().active, false)
  settingsSheetContent(scope)
  assert.deepEqual(opened, ['shared', scope])
  host.closeHostSettings()
  assert.equal(host.inputs().active, true)

  host.externalRouteActive = false
  assert.equal(host.inputs().active, false)
  host.externalRouteActive = true
  host.labVisibility.foreground = false
  assert.equal(host.inputs().active, false)
  host.labVisibility.foreground = true

  const key = new ReaderUnitKey('nh', '42', '42')
  // Exercise both surface watchers. Native depth saturates before the file budget does.
  const warmed = []
  const session = new ReaderPagedSession({
    async open(unit) { return new ReaderUnit(unit, 'book', 20) },
    async page(unit, i) { return new ReaderPage(unit.key, 'page-' + i, i) },
    adjacent: () => null,
  }, { cancellationMode: 'consumer-only', async load(p) { return new ReaderAsset('file:///' + p.key) } },
  { async preload(page) { warmed.push(page.sourceIndex) } })
  Object.assign(host, { session, unitKey: key, gallerySettings: scope, adapter: {}, translationRequestedPages: [],
    translationAutoFailedPages: [], autoReadStopRevision: 0, localGallery: false, wifi: false })
  const originalRequest = host.request
  host.request = { ...originalRequest, readingChrome: true }
  const surface = hostFixture(ui('ReaderSurface'), ['syncProcessingPolicy', 'onPreloadDepthChanged'], [],
    { ReaderProcessingPolicy })
  Object.assign(surface, { session, temporaryVariantOverride: { revision: 0,
    preference: (_scope, _index, _key, value) => value } })
  session.setViewportActive(true)
  session.setNeighborPreload(true)
  async function changeDepth(depth, policyFirst = false) {
    warmed.length = 0
    host.readerPresentation.preloadPages = depth
    host.syncPreloadDepth()
    Object.assign(surface, { variantPolicy: host.inputs().variantPolicy, preloadDepth: host.inputs().preloadDepth })
    if (!policyFirst) surface.onPreloadDepthChanged()
    surface.syncProcessingPolicy(session.snapshot(), null)
    if (policyFirst) surface.onPreloadDepthChanged()
    await new Promise(resolve => setImmediate(resolve))
    return warmed.slice().sort((a, b) => a - b)
  }
  await changeDepth(0)
  await session.open(key)
  await new Promise(resolve => setImmediate(resolve))
  assert.deepEqual(await changeDepth(5), [1, 2, 3, 4, 5])
  assert.deepEqual(await changeDepth(10, true), [6, 7, 8, 9, 10])
  assert.deepEqual(await changeDepth(0), [])
  host.readerPresentation.preloadWifiOnly = true
  assert.deepEqual(await changeDepth(10), [])
  host.localGallery = true
  assert.deepEqual(await changeDepth(10), [1, 2, 3, 4, 5, 6, 7, 8, 9, 10])
  host.readerPresentation.preloadWifiOnly = false

  // A retained whole page can be shown before the new selection has a progress receipt.
  const { ReaderDisplayPolicy } = load('ReaderDisplayMap')
  session.setPolicy(Object.assign(new ReaderDisplayPolicy(), { layout: 'continuous' }))
  await new Promise(resolve => setImmediate(resolve))
  const frame = session.snapshot().frames[0]
  session.reportPresentation(frame.slotId, frame.asset.assetRequestId, true, 800, 1200)
  host.openHostSettings()
  session.setViewportActive(false)
  session.setProcessingActive(false)
  session.setPolicy(new ReaderDisplayPolicy())
  host.openManualCrop()
  assert.equal(host.manualCropTarget.anchor.sourceIndexHint, 0)
  assert.equal(host.readerSettingsSheetShown, false)
  assert.equal(host.inputs().active, false)
  assert.equal(host.inputs().temporaryVariantActive, true)
  host.manualCropTarget = null
  host.request = originalRequest
  session.close()

  let confirm
  host.session = { snapshot: () => ({ phase: 'ready', unit: { key }, navigationRevision: 7, anchor: { sourceIndexHint: 0 } }) }
  host.getUIContext = () => ({ showAlertDialog(dialog) { confirm = dialog.secondaryButton.action } })
  const { hostActions: actions, variantPolicy } = host.inputs()
  assert.equal(variantPolicy.automaticNext, false)
  assert.deepEqual(Array.from(actions.items(), item => item.id), ['translate-page', 'translate-auto'])
  actions.request('translate-auto', key, 6, 0)
  assert.equal(confirm, undefined)
  actions.request('translate-auto', key, 7, 0)
  confirm()
  assert.equal(host.translationAutoEnabled, true)

  // Since 32ee03b6 the shared session schedules the next source even before its frame
  // exists. Exercise the host policy through the real coordinator, including current-page failure.
  for (const fail of [false, true]) {
    const prepared = []
    Object.assign(host, { translationBusyPage: 0, translationRequestedPages: [], translationReadyPages: [],
      translationAutoFailedPages: [], translationErrorPage: -1 })
    const session = new ReaderPagedSession({
      async open(unit) { return new ReaderUnit(unit, 'book', 4) },
      async page(unit, i) { return new ReaderPage(unit.key, 'page-' + i, i) },
      adjacent: () => null,
    }, {
      cancellationMode: 'consumer-only',
      async load(p) { return new ReaderAsset('original:' + p.key) },
      async prepareVariant(p, variant, identity) {
        prepared.push([p.unit.work, p.sourceIndex, variant, identity])
        if (fail && p.sourceIndex === 0) throw Error('translation unavailable')
        return { page: p, variant, identity, async load() { return new ReaderAsset('translated:' + p.key) } }
      },
    })
    const surface = hostFixture(ui('ReaderSurface'), ['syncProcessingPolicy'], [], { ReaderProcessingPolicy })
    Object.assign(surface, { session, variantPolicy: host.inputs().variantPolicy,
      temporaryVariantOverride: { revision: 0, preference: (_scope, _index, _key, value) => value } })
    session.setViewportActive(true)
    session.setNeighborPreload(false)
    session.setPreloadDepth(0)
    surface.syncProcessingPolicy(session.snapshot(), null)
    await session.open(key)
    await new Promise(resolve => setImmediate(resolve))
    assert.deepEqual(prepared.sort(), [['42', 0, 'translated', 'model-0'], ['42', 1, 'translated', 'model-1']])
    assert.equal(host.translationBusyPage, -1)
    assert.equal(host.translationErrorPage, fail ? 0 : -1)
    assert.equal(host.translationReadyPages.includes(1), true)
    assert.equal(host.translationReadyPages.includes(0), !fail)
    session.close()
  }
  // Reusing a translated page clears its old error just like a fresh result.
  host.inputs().variantPolicy.selectionCompleted(0, new core.ReaderVariantPreference('translated', 'model-0'), 'unchanged')
  assert.equal(host.translationErrorPage, -1)
  assert.equal(host.translationReadyPages.includes(0), true)
  console.log('PASS NextN host settings, external open, runtime preferences and auto-translation')
}
