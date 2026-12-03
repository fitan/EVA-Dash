//
//  EVADemoDrive — the showcase ride curve from the original EVA "Theatrical Final" demo.
//
//  The generic DemoRideSimulator tops out at ~76 km/h, so it never reaches the state
//  that sells the theme: 18 km/h cruise -> 45 km/h warp -> 118 km/h overlimit -> REGEN.
//  6.5 s loop, identical to the standalone demo timeline.
//

import Foundation

public final class EVADemoDrive {
    private var elapsed: TimeInterval = 0
    private var distanceKm: Double = 4.28
    private let cycle: Double = 6.5

    public init() {}

    public func advance(dt: TimeInterval) -> TelemetrySnapshot {
        elapsed = (elapsed + max(0.001, min(dt, 0.25))).truncatingRemainder(dividingBy: cycle)
        let t = elapsed

        var speed = 18.0
        var powerKw = 1.2
        var g = 0.4

        if t < 1.2 {
            let p = t / 1.2
            speed = 18.0 + p * 26.0
            powerKw = 1.2 + p * 3.0
            g = 0.4 + p * 0.8
        } else if t < 2.5 {
            let p = (t - 1.2) / 1.3
            let e = p * p * (3.0 - 2.0 * p)
            speed = 44.0 + e * 56.0
            powerKw = 4.2 + e * 4.8
            g = 1.2 + e * 1.4
        } else if t < 5.2 {
            let p = (t - 2.5) / 2.7
            let surge = 1.0 - pow(1.0 - p, 2.0)
            speed = 100.0 + surge * 18.0 + sin(t * 15.0) * 1.4
            powerKw = 9.0 + surge * 2.4 + sin(t * 18.0) * 0.4
            g = 2.6 + surge * 0.9
        } else {
            let p = (t - 5.2) / 1.3
            let b = 1.0 - (p * p * (3.0 - 2.0 * p))
            speed = 18.0 + b * 98.0
            powerKw = speed > 28.0 ? -2.6 * b : 0.9
            g = speed > 28.0 ? -1.2 * b : 0.2
        }
        if speed < 0.0 { speed = 0.0 }

        distanceKm += (speed / 3600.0) * dt

        return TelemetrySnapshot(
            speedKmh: speed,
            maxSpeedKmh: 118.0,
            avgSpeedKmh: 62.0,
            tripDistanceKm: distanceKm,
            tripDurationSec: 1512.0 + elapsed,
            altitudeMeters: 38.0,
            headingDegrees: 42.0,
            gpsAccuracyMeters: 3.8,
            hasGPSFix: true,
            longitudinalG: g,
            telemetrySource: .demo,
            vehiclePowerWatts: powerKw * 1000.0,
            peakPowerWatts: 11400.0,
            peakRegenWatts: -2600.0,
            vehicleBatteryPercent: 86 - Int(t * 0.4),
            vehicleBatteryVoltage: 79.4,
            vehicleRangeKm: 74.2 - t * 0.2,
            vehicleMainPowerOn: true,
            bleConnected: true,
            batteryLevel: 0.86,
            isSimulated: true,
            dashboardConnected: true,
            maxScaleKmh: 120.0
        )
    }
}
