//
//  EVACockpitTuning — runtime-tunable thresholds for the EVA cockpit.
//
//  Persisted in UserDefaults so the settings sheet can change them without a rebuild,
//  and overridable by environment variables for the macOS preview CLI.
//
//  Resolution order (first hit wins):
//    1. Environment variables  EVA_WARP_THRESHOLD / EVA_CRITICAL_THRESHOLD / EVA_IMPACT_FLASH
//    2. UserDefaults            evaWarpThresholdKmh / evaCriticalThresholdKmh / evaImpactFlashEnabled
//    3. Built-in defaults       45 km/h / 100 km/h / impact flash ON
//
//  `save()` writes UserDefaults and bumps `revision`; the GPU renderer compares that
//  revision every frame and hot-reloads, so changes apply without restarting.
//

import Foundation

public struct EVACockpitTuning: Equatable, Sendable {
    public static let warpKey = "evaWarpThresholdKmh"
    public static let criticalKey = "evaCriticalThresholdKmh"
    public static let impactKey = "evaImpactFlashEnabled"

    /// Speed at which the warp tunnel / clamp deployment starts.
    public var warpThresholdKmh: Double
    /// Speed at which the full emergency suite (hazard bands, 警告 hexes, error flood) triggers.
    public var criticalThresholdKmh: Double
    /// The 2-frame manga impact flash (white -> red) when crossing the critical threshold.
    public var impactFlashEnabled: Bool

    public init(warpThresholdKmh: Double = 45,
                criticalThresholdKmh: Double = 100,
                impactFlashEnabled: Bool = true) {
        self.warpThresholdKmh = warpThresholdKmh
        self.criticalThresholdKmh = criticalThresholdKmh
        self.impactFlashEnabled = impactFlashEnabled
    }

    // MARK: - Persistence

    /// Bumped on every save so renderers can hot-reload without polling UserDefaults.
    public private(set) nonisolated(unsafe) static var revision: Int = 0

    public static func load() -> EVACockpitTuning {
        var tuning = EVACockpitTuning()
        let env = ProcessInfo.processInfo.environment
        let defaults = UserDefaults.standard

        if let raw = env["EVA_WARP_THRESHOLD"] ?? defaults.object(forKey: warpKey).map({ "\($0)" }),
           let value = Double(raw) {
            tuning.warpThresholdKmh = value
        }
        if let raw = env["EVA_CRITICAL_THRESHOLD"] ?? defaults.object(forKey: criticalKey).map({ "\($0)" }),
           let value = Double(raw) {
            tuning.criticalThresholdKmh = value
        }
        if let raw = env["EVA_IMPACT_FLASH"] ?? defaults.object(forKey: impactKey).map({ "\($0)" }) {
            tuning.impactFlashEnabled = (raw == "1" || raw.lowercased() == "true" || raw.lowercased() == "on")
        }
        return tuning.normalized()
    }

    /// Persists to UserDefaults and notifies live renderers.
    public func save() {
        let defaults = UserDefaults.standard
        let clean = normalized()
        defaults.set(clean.warpThresholdKmh, forKey: Self.warpKey)
        defaults.set(clean.criticalThresholdKmh, forKey: Self.criticalKey)
        defaults.set(clean.impactFlashEnabled, forKey: Self.impactKey)
        Self.revision &+= 1
    }

    public static func resetToDefaults() {
        EVACockpitTuning().save()
    }

    public func normalized() -> EVACockpitTuning {
        var t = self
        t.warpThresholdKmh = min(max(10, t.warpThresholdKmh.rounded()), 120)
        t.criticalThresholdKmh = min(max(t.warpThresholdKmh + 5, t.criticalThresholdKmh.rounded()), 200)
        return t
    }

    // MARK: - Derived trigger points (shown in the settings sheet)

    private var span: Double { max(1, criticalThresholdKmh - warpThresholdKmh) }

    /// Inverse smoothstep: the normalized warp value that first reaches `target`.
    private func rawWarp(for target: Double) -> Double {
        var lo = 0.0
        var hi = 1.0
        var i = 0
        while i < 24 {
            let mid = (lo + hi) * 0.5
            let v = mid * mid * (3.0 - 2.0 * mid)
            if v < target { lo = mid } else { hi = mid }
            i += 1
        }
        return (lo + hi) * 0.5
    }

    /// Hydraulic pistons extend (deploy = warp * 1.45 > 0.05).
    public var pistonSpeedKmh: Double { warpThresholdKmh + span * rawWarp(for: 0.05 / 1.45) }
    /// Radial sparks + four-corner lightning arcs appear (warp > 0.18).
    public var sparkSpeedKmh: Double { warpThresholdKmh + span * rawWarp(for: 0.18) }
    /// L.C.L. bubbles have fully faded out (warp > 0.6).
    public var bubbleFadeSpeedKmh: Double { warpThresholdKmh + span * rawWarp(for: 0.6) }
    /// Restraint clamps fully deployed and the inner gear ring fully lit (warp >= 1/1.45).
    public var clampFullSpeedKmh: Double { warpThresholdKmh + span * rawWarp(for: 1.0 / 1.45) }

    /// Compact summary for a settings row subtitle.
    public var summaryText: String {
        "warp \(Int(warpThresholdKmh)) · 告警 \(Int(criticalThresholdKmh)) km/h"
    }
}
