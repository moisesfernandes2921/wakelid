import Foundation
import IOKit.ps

/// Leitura da bateria (IOPSCopyPowerSourcesInfo).
enum Bateria {
    /// (percentual, naTomada). percentual nil se não há bateria (desktop).
    static func ler() -> (percentual: Int?, naTomada: Bool) {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let lista = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else { return (nil, true) }
        let fonte = IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue() as String?
        let naTomada = (fonte != kIOPSBatteryPowerValue)
        for ps in lista {
            guard let d = IOPSGetPowerSourceDescription(info, ps)?.takeUnretainedValue() as? [String: Any],
                  let cap = d[kIOPSCurrentCapacityKey] as? Int, let max = d[kIOPSMaxCapacityKey] as? Int, max > 0 else { continue }
            return (cap * 100 / max, naTomada)
        }
        return (nil, naTomada)
    }
}
