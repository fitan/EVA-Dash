//
//  EVACockpitTuning — runtime-tunable thresholds for the EVA cockpit.
//
//  Resolution order (first hit wins):
//    1. Environment variables  EVA_WARP_THRESHOLD / EVA_CRITICAL_THRESHOLD / EVA_IMPACT_FLASH
//    2. UserDefaults            evaWarpThresholdKmh / evaCriticalThresholdKmh / evaImpactFlashEnabled
//    3. Built-in defaults       45 km/h / 100 km/h / impact flash ON
//
//  The preview CLI turns `--eva-warp/--eva-critical/--eva-impact` into the env vars,
//  so the same knobs work for the macOS preview and the iOS app.
//

import Foundation

public struct EVACockpitTuning: Equatable, Sendable {
    /// Speed at which the warp tunnel / clamp deployment starts.
    public var warpThresholdKmh: Double
    /// Speed at which the full emergency suite (hazard bands, 警告 hexes, error flood) triggers.
    public var criticalThresholdKmh: Double
    /// The 2-frame manga impact flash (white -> red) on crossing the critical threshold.
    public var impactFlashEnabled: Bool

    public init(warpThresholdKmh: Double = 45,
                criticalThresholdKmh: Double = 100,
                impactFlashEnabled: Bool = true) {
        self.warpThresholdKmh = warpThresholdKmh
        self.criticalThresholdKmh = criticalThresholdKmh
        self.impactFlashEnabled = impactFlashEnabled
    }

    public static func load() -> EVACockpitTuning {
        var tuning = EVACockpitTuning()
        let env = ProcessInfo.processInfo.environment
        let defaults = UserDefaults.standard

        if let raw = env["EVA_WARP_THRESHOLD"] ?? defaults.object(forKey: "evaWarpThresholdKmh").map({ "\($0)" }),
           let value = Double(raw) {
            tuning.warpThresholdKmh = value
        }
        if let raw = env["EVA_CRITICAL_THRESHOLD"] ?? defaults.object(forKey: "evaCriticalThresholdKmh").map({ "\($0)" }),
           let value = Double(raw) {
            tuning.criticalThresholdKmh = value
        }
        if let raw = env["EVA_IMPACT_FLASH"] ?? defaults.object(forKey: "evaImpactFlashEnabled").map({ "\($0)" }) {
            tuning.impactFlashEnabled = (raw == "1" || raw.lowercased() == "true" || raw.lowercased() == "on")
        }

        if tuning.criticalThresholdKmh <= tuning.warpThresholdKmh {
            tuning.criticalThresholdKmh = tuning.warpThresholdKmh + 1
        }
        return tuning
    }
}
