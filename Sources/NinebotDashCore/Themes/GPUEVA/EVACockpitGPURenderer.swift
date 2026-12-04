//
//  EVACockpitGPURenderer — thin adapter between NinebotDashCore telemetry and the
//  original EVA "Theatrical Final" Metal + SpriteKit renderer (v11).
//
//  iOS / macOS only: renders the full GPU look (NERV honeycomb tunnel, A.T. field
//  refraction, 4-tap radial motion blur, ACES tone mapping) that the DashCanvas
//  vector backend physically cannot express. Android keeps the DashCanvas twin.
//

import CoreVideo
import Foundation
import Metal
import SpriteKit

public final class EVACockpitGPURenderer {
    public static let width = 848
    public static let height = 480

    private let renderer: EVAGPUMetalRenderer
    private let scene: EVAGPUHUDScene
    private let spriteRenderer: SKRenderer
    private var textureCache: CVMetalTextureCache?
    private var pool: CVPixelBufferPool?

    private var lastTick = ProcessInfo.processInfo.systemUptime
    private var elapsed: Float = 0
    /// Seconds since the speed first crossed the critical threshold; drives the
    /// progressive reveal of the 警告 hexes and the NERV error pop-ups, like v11.
    private var criticalElapsed: Float = 0
    private var didWarmUp = false
    private let designSize = CGSize(width: 800, height: 480)

    /// Runtime-tunable thresholds (warp / critical / impact flash).
    public var tuning = EVACockpitTuning.load() {
        didSet { scene.impactFlashEnabled = tuning.impactFlashEnabled }
    }
    private var appliedTuningRevision: Int = EVACockpitTuning.revision

    public init?() {
        guard let r = EVAGPUMetalRenderer() else { return nil }
        renderer = r

        let s = EVAGPUHUDScene(size: designSize)
        s.scaleMode = .aspectFit
        // Building the node tree needs an SKView; the scene itself is rendered by SKRenderer.
        s.didMove(to: SKView(frame: CGRect(origin: .zero, size: designSize)))
        s.headless = true
        s.impactFlashEnabled = tuning.impactFlashEnabled
        s.theme = .eva01Unit
        s.metalRenderer = r
        scene = s

        spriteRenderer = SKRenderer(device: r.deviceRef)

        CVMetalTextureCacheCreate(nil, nil, r.deviceRef, nil, &textureCache)

        let attrs: [String: Any] = [
            kCVPixelBufferMetalCompatibilityKey as String: true,
            kCVPixelBufferIOSurfacePropertiesKey as String: [:],
        ]
        CVPixelBufferPoolCreate(nil, nil, [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: Self.width,
            kCVPixelBufferHeightKey as String: Self.height,
        ].merging(attrs) { _, new in new } as CFDictionary, &pool)

        spriteRenderer.scene = s
        s.applyFiveInchSafeArea()
    }

    private var lastBatteryPercent = 86

    /// Renders one 848x480 frame of the EVA cockpit for the given telemetry snapshot.
    /// Native overlay keep-outs are painted pure black afterwards: the Metal tunnel is
    /// full-bleed, but the spec requires 0-pixel intrusion into the firmware's regions.
    public func render(snapshot: TelemetrySnapshot, screen: DashScreenProfile = .fiveInch) -> CVPixelBuffer? {
        // Hot-reload thresholds saved by the in-app settings sheet (no restart needed).
        if EVACockpitTuning.revision != appliedTuningRevision {
            appliedTuningRevision = EVACockpitTuning.revision
            tuning = EVACockpitTuning.load()
        }
        let now = ProcessInfo.processInfo.systemUptime
        let dt = Float(min(max(now - lastTick, 0.001), 0.1))
        lastTick = now
        elapsed += dt

        let mapped = map(snapshot, holdBattery: lastBatteryPercent)
        lastBatteryPercent = mapped.1
        var tel = mapped.0
        if tel.isCriticalOverlimit {
            criticalElapsed += dt
            tel.criticalElapsed = criticalElapsed
        } else {
            criticalElapsed = 0
            tel.criticalElapsed = 0
        }
        renderer.theme = .eva01Unit
        renderer.telemetry = tel
        renderer.advance(dt: dt)
        scene.apply(tel, time: elapsed)

        let cvRet: CVReturn
        var pixelBuffer: CVPixelBuffer?
        if let pool {
            cvRet = CVPixelBufferPoolCreatePixelBuffer(nil, pool, &pixelBuffer)
        } else {
            cvRet = CVPixelBufferCreate(nil, Self.width, Self.height, kCVPixelFormatType_32BGRA,
                                       [
                                        kCVPixelBufferMetalCompatibilityKey as String: true,
                                        kCVPixelBufferIOSurfacePropertiesKey as String: [:],
                                       ] as CFDictionary, &pixelBuffer)
        }
        guard cvRet == kCVReturnSuccess, let pb = pixelBuffer, let cache = textureCache else {
            fputs("[EVA-GPU] pixel buffer lease failed ret=\(cvRet)\n", stderr)
            return nil
        }

        CVPixelBufferLockBaseAddress(pb, [])
        defer { CVPixelBufferUnlockBaseAddress(pb, []) }

        var cvTexture: CVMetalTexture?
        let status = CVMetalTextureCacheCreateTextureFromImage(
            nil, cache, pb, nil, .bgra8Unorm, Self.width, Self.height, 0, &cvTexture
        )
        guard status == kCVReturnSuccess,
              let cvTexture,
              let texture = CVMetalTextureGetTexture(cvTexture) else {
            fputs("[EVA-GPU] CVMetalTexture failed status=\(status)\n", stderr)
            return nil
        }

        // Metal tunnel (clears the buffer), then the SpriteKit HUD composited on top.
        renderer.render(into: texture)

        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = texture
        pass.colorAttachments[0].loadAction = .load
        pass.colorAttachments[0].storeAction = .store

        guard let commandBuffer = renderer.queue.makeCommandBuffer() else { return nil }
        spriteRenderer.update(atTime: TimeInterval(elapsed))
        spriteRenderer.render(
            withViewport: CGRect(x: 0, y: 0, width: Self.width, height: Self.height),
            commandBuffer: commandBuffer,
            renderPassDescriptor: pass
        )
        commandBuffer.commit()
        commandBuffer.waitUntilCompleted()

        CVMetalTextureCacheFlush(cache, 0)
        maskKeepouts(in: pb, screen: screen)
        return pb
    }

    // MARK: - Keep-out masking

    private func maskKeepouts(in pb: CVPixelBuffer, screen: DashScreenProfile) {
        let rects = Self.keepoutPixelRects(screen: screen, width: Self.width, height: Self.height)
        guard !rects.isEmpty else { return }

        CVPixelBufferLockBaseAddress(pb, [])
        defer { CVPixelBufferUnlockBaseAddress(pb, []) }
        guard let base = CVPixelBufferGetBaseAddress(pb) else { return }
        let bpr = CVPixelBufferGetBytesPerRow(pb)

        for r in rects {
            guard r.x1 > r.x0, r.y1 > r.y0 else { continue }
            for y in r.y0..<r.y1 {
                let row = base.advanced(by: y * bpr)
                for x in r.x0..<r.x1 {
                    // BGRA, premultiplied: pure black, opaque alpha
                    let px = row.advanced(by: x * 4)
                    px.storeBytes(of: UInt8(0), as: UInt8.self)
                    px.advanced(by: 1).storeBytes(of: UInt8(0), as: UInt8.self)
                    px.advanced(by: 2).storeBytes(of: UInt8(0), as: UInt8.self)
                    px.advanced(by: 3).storeBytes(of: UInt8(255), as: UInt8.self)
                }
            }
        }
    }

    static func keepoutPixelRects(
        screen: DashScreenProfile,
        width: Int,
        height: Int
    ) -> [(x0: Int, y0: Int, x1: Int, y1: Int)] {
        var out: [(x0: Int, y0: Int, x1: Int, y1: Int)] = []
        let w = Double(width)
        let h = Double(height)

        func add(_ x: Double, _ y: Double, _ rw: Double, _ rh: Double) {
            let x0 = Int(x.rounded(.down))
            let y0 = Int(y.rounded(.down))
            let x1 = Int((x + rw).rounded(.up))
            let y1 = Int((y + rh).rounded(.up))
            out.append((max(0, x0), max(0, y0), min(width, x1), min(height, y1)))
        }

        if screen.topInset > 0 { add(0, 0, w, screen.topInset) }
        if screen.bottomInset > 0 { add(0, h - screen.bottomInset, w, screen.bottomInset) }
        if screen.leftInset > 0 { add(0, 0, screen.leftInset, h) }
        if screen.rightInset > 0 { add(w - screen.rightInset, 0, screen.rightInset, h) }
        if let fk = screen.floatingKeepout {
            add(fk.minX, fk.minY, fk.width, fk.height)
        }
        for ex in screen.extraKeepouts {
            add(ex.minX, ex.minY, ex.width, ex.height)
        }
        return out
    }

    /// Warms up SpriteKit label/glow textures so the first live frame has no white blocks.
    public func warmUp() {
        guard !didWarmUp else { return }
        didWarmUp = true
        var seed = TelemetrySnapshot()
        seed.speedKmh = 40
        for _ in 0..<6 {
            _ = render(snapshot: seed)
        }
        lastTick = ProcessInfo.processInfo.systemUptime
    }

    private func map(_ s: TelemetrySnapshot, holdBattery: Int) -> (EVAGPUTelemetry, Int) {
        var t = EVAGPUTelemetry()
        t.speedKmh = Float(max(0, s.speedKmh))
        t.warpThresholdKmh = Float(tuning.warpThresholdKmh)
        t.criticalThresholdKmh = Float(tuning.criticalThresholdKmh)

        var battery = holdBattery
        if let pct = s.vehicleBatteryPercent {
            // Real vehicle battery only — never substitute the phone battery.
            battery = pct
            t.batteryPercent = pct
        } else {
            t.batteryPercent = holdBattery
        }

        if let range = s.vehicleRangeKm {
            t.rangeKm = Float(range)
        }
        t.powerKw = Float((s.vehiclePowerWatts ?? 0) / 1000.0)
        t.accelG = Float(s.longitudinalG)
        t.syncRate = Float(min(480, 62 + max(0, s.speedKmh) * 3.4))
        t.navDistM = Int(s.navigation?.remainingDistanceMeters ?? 0)

        if s.tirePressure.hasSamples,
           let front = s.tirePressure.frontPressureBar,
           let rear = s.tirePressure.rearPressureBar {
            t.tpmsText = "F " + String(format: "%.1f", front) + "  R " + String(format: "%.1f", rear)
        } else {
            t.tpmsText = ""
        }
        return (t, battery)
    }
}
