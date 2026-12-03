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
    private var didWarmUp = false
    private let designSize = CGSize(width: 800, height: 480)

    /// Runtime-tunable thresholds (warp / critical / impact flash).
    public var tuning = EVACockpitTuning.load() {
        didSet { scene.impactFlashEnabled = tuning.impactFlashEnabled }
    }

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
    }

    private var lastBatteryPercent = 86

    /// Renders one 848x480 frame of the EVA cockpit for the given telemetry snapshot.
    public func render(snapshot: TelemetrySnapshot) -> CVPixelBuffer? {
        let now = ProcessInfo.processInfo.systemUptime
        let dt = Float(min(max(now - lastTick, 0.001), 0.1))
        lastTick = now
        elapsed += dt

        let mapped = map(snapshot, holdBattery: lastBatteryPercent)
        lastBatteryPercent = mapped.1
        let tel = mapped.0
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
        return pb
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
        if s.speedKmh >= tuning.criticalThresholdKmh {
            t.criticalElapsed = 1.0
        }
        return (t, battery)
    }
}
