import { connection } from '@kit.NetworkKit'
import { BusinessError } from '@kit.BasicServicesKit'
import { DiagnosticLogger } from '../diagnostics/DiagnosticLogger'

/** Host network policy only; visible page loading never uses this gate. */
export function readerPreloadNetworkIsWifi(): boolean {
  try {
    const network = connection.getDefaultNetSync()
    return network.netId !== 0 && connection.getNetCapabilitiesSync(network).bearerTypes
      .includes(connection.NetBearType.BEARER_WIFI)
  } catch (_error) { return false }
}

export function readerRemotePreloadAllowed(wifiOnly: boolean): boolean {
  return !wifiOnly || readerPreloadNetworkIsWifi()
}

/** One subscription for the live reader. It updates demand without replacing its session. */
export class ReaderPreloadNetworkMonitor {
  private network: connection.NetConnection | null = null
  private disposed: boolean = false
  private lastWifi: boolean | undefined = undefined

  constructor(onChange: (wifi: boolean) => void) {
    const publish = (): void => {
      if (this.disposed) return
      const wifi = readerPreloadNetworkIsWifi()
      if (this.lastWifi === wifi) return
      this.lastWifi = wifi
      onChange(wifi)
    }
    publish()
    try {
      const network = connection.createNetConnection()
      network.on('netAvailable', publish)
      network.on('netCapabilitiesChange', publish)
      network.on('netLost', publish)
      network.on('netUnavailable', publish)
      network.register((error: BusinessError): void => {
        if (error) {
          DiagnosticLogger.exception('reader', 'preload_network_observer_failed', error)
          return
        }
        this.network = network
        // A quick close can win the race with registration.
        if (this.disposed) this.dispose()
        else publish()
      })
    } catch (error) {
      DiagnosticLogger.exception('reader', 'preload_network_observer_failed', error as Error)
    }
  }

  dispose(): void {
    this.disposed = true
    const network = this.network
    this.network = null
    try {
      network?.unregister((error: BusinessError): void => {
        if (error) DiagnosticLogger.exception('reader', 'preload_network_observer_stop_failed', error)
      })
    } catch (error) {
      DiagnosticLogger.exception('reader', 'preload_network_observer_stop_failed', error as Error)
    }
  }
}
