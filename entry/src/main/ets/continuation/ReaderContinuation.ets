import { AbilityConstant, common, Want, wantConstant } from '@kit.AbilityKit'
import { AppStorageV2 } from '@kit.ArkUI'
import { DiagnosticLogger, connectReaderContinuationSettings, connectReaderOverlayNavigation,
  connectSafeMode } from 'shared'

const READER_CONTINUATION_KEY: string = 'nextn.reader.continuation.v1'
const MAX_CONTINUATION_LENGTH: number = 512

export class ReaderContinuationPayload {
  readonly gid: string
  readonly index: number

  constructor(gid: string, index: number) {
    this.gid = gid
    this.index = index
  }
}

@ObservedV2
export class ReaderContinuationRuntime {
  @Trace pending: ReaderContinuationPayload | null = null
  @Trace revision: number = 0
  @Trace ready: boolean = false
}

export function connectReaderContinuationRuntime(): ReaderContinuationRuntime {
  return AppStorageV2.connect(ReaderContinuationRuntime, 'v2_readerContinuationRuntime',
    () => new ReaderContinuationRuntime())!
}

/** Only the gallery locator and current page travel in the system continuation Want. */
export class ReaderContinuation {
  private static missionEnabled: boolean | null = null
  private static missionRequest: number = 0

  static syncMission(context: common.UIAbilityContext, foreground: boolean): void {
    const active = foreground && ReaderContinuation.source() !== null
    if (active === ReaderContinuation.missionEnabled) return
    ReaderContinuation.missionEnabled = active
    const request = ++ReaderContinuation.missionRequest
    const state = active ? AbilityConstant.ContinueState.ACTIVE : AbilityConstant.ContinueState.INACTIVE
    void context.setMissionContinueState(state).catch((error: Error): void => {
      if (request === ReaderContinuation.missionRequest) ReaderContinuation.missionEnabled = null
      DiagnosticLogger.warn('continuation', 'mission_state_failed', error.message)
    })
  }

  static onContinue(wantParam: Record<string, Object>): AbilityConstant.OnContinueResult {
    const payload = ReaderContinuation.source()
    if (payload === null) return AbilityConstant.OnContinueResult.REJECT
    wantParam[READER_CONTINUATION_KEY] = JSON.stringify(payload)
    wantParam[wantConstant.Params.SUPPORT_CONTINUE_PAGE_STACK_KEY] = false
    wantParam[wantConstant.Params.SUPPORT_CONTINUE_SOURCE_EXIT_KEY] = false
    return AbilityConstant.OnContinueResult.AGREE
  }

  static receive(want: Want): void {
    const runtime = connectReaderContinuationRuntime()
    runtime.ready = false
    runtime.pending = ReaderContinuation.decode(want.parameters?.[READER_CONTINUATION_KEY])
    runtime.revision++
  }

  static dispose(): void {
    ReaderContinuation.missionRequest++
    ReaderContinuation.missionEnabled = null
    const runtime = connectReaderContinuationRuntime()
    runtime.pending = null
    runtime.ready = false
  }

  private static source(): ReaderContinuationPayload | null {
    const overlay = connectReaderOverlayNavigation()
    const params = overlay.activeReader
    if (!connectReaderContinuationSettings().enabled || connectSafeMode().restricted() ||
      !params || !overlay.visible || overlay.closing) return null
    const index = overlay.observedPage
    const gid = String(params.galleryId)
    return ReaderContinuation.valid(gid, index) ? new ReaderContinuationPayload(gid, index) : null
  }

  private static decode(raw: Object | undefined): ReaderContinuationPayload | null {
    if (typeof raw !== 'string' || raw.length === 0 || raw.length > MAX_CONTINUATION_LENGTH) return null
    try {
      const data = JSON.parse(raw) as ReaderContinuationPayload
      if (data !== null && ReaderContinuation.valid(data.gid, data.index)) {
        return new ReaderContinuationPayload(data.gid, data.index)
      }
    } catch (_) {}
    return null
  }

  private static valid(gid: string, index: number): boolean {
    return typeof gid === 'string' && /^[1-9]\d{0,14}$/.test(gid) &&
      Number.isSafeInteger(index) && index >= 0 && index < 100000
  }
}
