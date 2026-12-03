//
//  v8-render — offscreen macOS harness for
//  source-2/NinebotEVA_TheatricalFinal ("Audited 100% Visual Parity Edition")
//
//  Metal tunnel background + SpriteKit HUD -> PNG frames + GIF.
//  No Xcode / no iOS SDK required. Original iOS project is untouched.
//

import Foundation
import Metal
import SpriteKit
import simd
import CoreVideo
#if canImport(UIKit)
import UIKit
#endif

// MARK: - Theme Presets

public enum EVAGPUTheme: String, CaseIterable, Identifiable {
    case eva01Unit    = "EVA-01 初号机"
    case eva02Asuka   = "EVA-02 明日香"
    case cyberDynamic = "MK-IV 动态"
    public var id: String { rawValue }
}

struct EVAGPUPalette {
    var bg: SIMD3<Float>
    var primary: SIMD3<Float>
    var secondary: SIMD3<Float>
    var warp: SIMD3<Float>
    var warpSec: SIMD3<Float>
    var atField: SIMD3<Float>
    var headerTitle: String
    var modeBadge: String
    var overdriveButton: String
    var songTitle: String
    var roadLabel: String

    var primarySK: SKColor { SKColor(red: CGFloat(primary.x), green: CGFloat(primary.y), blue: CGFloat(primary.z), alpha: 1) }
    var secondarySK: SKColor { SKColor(red: CGFloat(secondary.x), green: CGFloat(secondary.y), blue: CGFloat(secondary.z), alpha: 1) }
    var bgPanelSK: SKColor { SKColor(red: CGFloat(bg.x) + 0.02, green: CGFloat(bg.y) + 0.02, blue: CGFloat(bg.z) + 0.03, alpha: 0.78) }
}

func resolvePalette(theme: EVAGPUTheme, speed: Float, warpThreshold: Float, crit: Bool) -> EVAGPUPalette {
    switch theme {
    case .eva01Unit:
        if speed < warpThreshold {
            return EVAGPUPalette(
                bg: SIMD3(0.035, 0.020, 0.070), primary: SIMD3(0.659, 0.333, 0.969),
                secondary: SIMD3(0.224, 1.000, 0.078), warp: SIMD3(0.659, 0.333, 0.969),
                warpSec: SIMD3(0.224, 1.000, 0.078), atField: SIMD3(0.753, 0.267, 1.000),
                headerTitle: speed < 26 ? "NERV // EVA-01 初号機" : "EVA-01 // 神経接続 SYNC",
                modeBadge: speed < 26 ? "初号機 // NORMAL" : "同步 // SYNC",
                overdriveButton: "覚醒待機 ARMED",
                songTitle: "CRUEL ANGEL'S THESIS",
                roadLabel: "第3新東京市 初号通路 →"
            )
        } else {
            return EVAGPUPalette(
                bg: SIMD3(0.047, 0.016, 0.063), primary: SIMD3(1.000, 0.078, 0.282),
                secondary: SIMD3(0.224, 1.000, 0.078), warp: SIMD3(0.950, 0.090, 0.340),
                warpSec: SIMD3(0.224, 1.000, 0.078), atField: SIMD3(1.000, 0.165, 0.431),
                headerTitle: crit ? "緊急警告 // 限界突破 OVERLIMIT" : "警告 // 初号機 覚醒 BERSERK",
                modeBadge: crit ? "⚠ 限界突破 OVERLIMIT" : "覚醒 // BERSERK",
                overdriveButton: crit ? "制御不能 ERROR" : "暴走 BERSERK",
                songTitle: "CRUEL ANGEL'S THESIS",
                roadLabel: "第3新東京市 初号通路 →"
            )
        }
    case .eva02Asuka:
        if speed < warpThreshold {
            return EVAGPUPalette(
                bg: SIMD3(0.059, 0.016, 0.024), primary: SIMD3(1.000, 0.118, 0.220),
                secondary: SIMD3(1.000, 0.686, 0.000), warp: SIMD3(1.000, 0.118, 0.220),
                warpSec: SIMD3(1.000, 0.686, 0.000), atField: SIMD3(1.000, 0.647, 0.000),
                headerTitle: speed < 26 ? "NERV // EVA-02 明日香" : "EVA-02 // 戦闘態勢 SYNC",
                modeBadge: speed < 26 ? "弐号機 // NORMAL" : "戦闘 // SYNC",
                overdriveButton: "獣化待機 ARMED",
                songTitle: "ASUKA STRIKES! - SHIRO",
                roadLabel: "第3新東京市 弐号路 →"
            )
        } else {
            return EVAGPUPalette(
                bg: SIMD3(0.071, 0.012, 0.020), primary: SIMD3(1.000, 0.047, 0.141),
                secondary: SIMD3(0.650, 0.850, 0.100), warp: SIMD3(1.000, 0.055, 0.149),
                warpSec: SIMD3(1.000, 0.686, 0.000), atField: SIMD3(1.000, 0.588, 0.000),
                headerTitle: crit ? "緊急警告 // 獣化限界 OVERLIMIT" : "裏コード // THE BEAST 獣化",
                modeBadge: crit ? "⚠ 限界突破 777" : "獣化 // THE BEAST",
                overdriveButton: "THE BEAST 777",
                songTitle: "ASUKA STRIKES! - SHIRO",
                roadLabel: "第3新東京市 弐号路 →"
            )
        }
    case .cyberDynamic:
        if speed < 26.0 {
            return EVAGPUPalette(
                bg: SIMD3(0.016, 0.031, 0.071), primary: SIMD3(0.000, 0.894, 1.000),
                secondary: SIMD3(0.376, 0.647, 0.980), warp: SIMD3(0.000, 0.824, 1.000),
                warpSec: SIMD3(0.545, 0.361, 0.965), atField: SIMD3(0.000, 0.941, 1.000),
                headerTitle: "NINEBOT // CYBER-OS MK-IV", modeBadge: "DRIVE", overdriveButton: "ARMED",
                songTitle: "NIGHTCALL - KAVINSKY", roadLabel: "科技园中路 →"
            )
        } else if speed < warpThreshold {
            return EVAGPUPalette(
                bg: SIMD3(0.039, 0.027, 0.031), primary: SIMD3(1.000, 0.451, 0.078),
                secondary: SIMD3(1.000, 0.745, 0.235), warp: SIMD3(1.000, 0.412, 0.059),
                warpSec: SIMD3(1.000, 0.176, 0.275), atField: SIMD3(1.000, 0.550, 0.100),
                headerTitle: "SPORT // TACTICAL ENGAGED", modeBadge: "SPORT", overdriveButton: "ARMED",
                songTitle: "NIGHTCALL - KAVINSKY", roadLabel: "科技园中路 →"
            )
        } else {
            return EVAGPUPalette(
                bg: SIMD3(0.031, 0.020, 0.039), primary: SIMD3(1.000, 0.094, 0.243),
                secondary: SIMD3(0.000, 0.933, 1.000), warp: SIMD3(1.000, 0.063, 0.267),
                warpSec: SIMD3(0.000, 0.902, 1.000), atField: SIMD3(1.000, 0.250, 0.350),
                headerTitle: crit ? "CRITICAL // OVERLIMIT >100" : "HYPER VORTEX // GYRO-LOCK",
                modeBadge: crit ? "⚠ OVERLIMIT" : "HYPER", overdriveButton: "IGNITED",
                songTitle: "NIGHTCALL - KAVINSKY", roadLabel: "科技园中路 →"
            )
        }
    }
}

// MARK: - Telemetry & Metal Uniforms

public struct EVAGPUTelemetry {
    public var speedKmh: Float = 18.0
    public var batteryPercent: Int = 86
    public var rangeKm: Float = 74.2
    public var powerKw: Float = 1.2
    public var accelG: Float = 0.4
    public var syncRate: Float = 62.0
    public var navDistM: Int = 180
    public var atFieldPhase: Float = 0.0
    public var flareIntensity: Float = 0.0
    public var criticalElapsed: Float = 0.0
    /// Compact TPMS string, e.g. "F 2.4  R 2.6" — empty hides the row entirely.
    public var tpmsText: String = ""

    public var warpThresholdKmh: Float = 45.0
    public var criticalThresholdKmh: Float = 100.0

    public var warpIntensity: Float {
        let span = max(1.0, criticalThresholdKmh - warpThresholdKmh)
        let raw = max(0.0, min(1.0, (speedKmh - warpThresholdKmh) / span))
        return raw * raw * (3.0 - 2.0 * raw)
    }

    public var isCriticalOverlimit: Bool { speedKmh >= criticalThresholdKmh }
    public var isRegen: Bool { powerKw < -0.1 }
    public var isTacticalRightSlot: Bool { speedKmh >= 26.0 }
}

struct EVAGPUUniforms {
    var time: Float
    var speedKmh: Float
    var warpIntensity: Float
    var tunnelPhase: Float
    var atFieldPhase: Float
    var flareIntensity: Float
    var criticalLevel: Float
    var shakeAngle: Float
    var zoomPulse: Float
    var shakeOffset: SIMD2<Float>
    var resolution: SIMD2<Float>
    var bgColor: SIMD3<Float>
    var primaryColor: SIMD3<Float>
    var secondaryColor: SIMD3<Float>
    var warpColor: SIMD3<Float>
    var warpSecColor: SIMD3<Float>
    var atFieldColor: SIMD3<Float>
}

// MARK: - Mock Telemetry Simulator

public final class EVAGPUSimulator {
    private var elapsed: Float = 0.0
    private let cycle: Float = 6.5

    public init() {}

    public func step(dt: Float) -> EVAGPUTelemetry {
        elapsed = (elapsed + dt).truncatingRemainder(dividingBy: cycle)
        let t = elapsed
        var d = EVAGPUTelemetry()

        if t < 1.2 {
            let p = t / 1.2
            d.speedKmh = 18.0 + p * 26.0
            d.powerKw = 1.2 + p * 3.0
            d.accelG = 0.4 + p * 0.8
            d.syncRate = 62.0 + p * 38.0
            d.navDistM = max(50, Int(180.0 - p * 120.0))
        } else if t < 2.5 {
            let p = (t - 1.2) / 1.3
            let e = p * p * (3.0 - 2.0 * p)
            d.speedKmh = 44.0 + e * 56.0
            d.powerKw = 4.2 + e * 4.8
            d.accelG = 1.2 + e * 1.4
            d.syncRate = 100.0 + e * 299.0
            d.navDistM = 50
        } else if t < 5.2 {
            let p = (t - 2.5) / 2.7
            let surge = 1.0 - pow(1.0 - p, 2.0)
            d.speedKmh = 100.0 + surge * 18.0 + sin(t * 15.0) * 1.4
            d.powerKw = 9.0 + surge * 2.4 + sin(t * 18.0) * 0.4
            d.accelG = 2.6 + surge * 0.9
            d.syncRate = 400.0 + surge * 88.8
            d.criticalElapsed = t - 2.5
        } else {
            let p = (t - 5.2) / 1.3
            let b = 1.0 - (p * p * (3.0 - 2.0 * p))
            d.speedKmh = 18.0 + b * 98.0
            d.powerKw = d.speedKmh > 28 ? -2.6 * b : 0.9
            d.accelG = d.speedKmh > 28 ? -1.2 * b : 0.2
            d.syncRate = 62.0 + b * 320.0
        }

        if t >= 1.22 && t < 2.05 { d.atFieldPhase = (t - 1.22) / 0.83 }
        else if t >= 2.50 && t < 3.35 { d.atFieldPhase = (t - 2.50) / 0.85 }
        else if t >= 3.85 && t < 4.70 { d.atFieldPhase = (t - 3.85) / 0.85 }

        d.flareIntensity = max(d.atFieldPhase > 0 ? sin(d.atFieldPhase * .pi) : 0, d.warpIntensity * 0.55)
        d.batteryPercent = 86 - Int(t * 0.4)
        d.rangeKm = 74.2 - t * 0.2
        return d
    }
}
// MARK: - Offscreen Metal renderer (macOS CLI; replaces the MTKView-based one)

public final class EVAGPUMetalRenderer {
    let deviceRef: MTLDevice
    let queue: MTLCommandQueue
    private var pipeline: MTLRenderPipelineState?
    private var elapsedTime: Float = 0
    private var tunnelPhase: Float = 0

    var theme: EVAGPUTheme = .eva01Unit
    var telemetry = EVAGPUTelemetry()
    var latestShakeUV = SIMD2<Float>(0, 0)
    var latestShakeDeg: Float = 0

    init?(device: MTLDevice? = nil) {
        guard let dev = device ?? MTLCreateSystemDefaultDevice(),
              let q = dev.makeCommandQueue() else { return nil }
        deviceRef = dev
        queue = q
        let library: MTLLibrary
        do {
            library = try dev.makeLibrary(source: EVACockpitShaderSource.source, options: nil)
        } catch {
            fputs("[EVA-GPU] makeLibrary failed: \(error)\n", stderr)
            return nil
        }
        guard let vertex = library.makeFunction(name: "cyberFullscreenVertex"),
              let fragment = library.makeFunction(name: "cyberTunnelFragment") else {
            fputs("[EVA-GPU] shader entry points missing\n", stderr)
            return nil
        }
        let desc = MTLRenderPipelineDescriptor()
        desc.vertexFunction = vertex
        desc.fragmentFunction = fragment
        desc.colorAttachments[0].pixelFormat = .bgra8Unorm
        guard let created = try? dev.makeRenderPipelineState(descriptor: desc) else { return nil }
        pipeline = created
    }

    func advance(dt: Float) {
        elapsedTime += dt
        let warp = telemetry.warpIntensity
        let crit: Float = telemetry.isCriticalOverlimit ? 1.0 : 0.0
        let dir: Float = (telemetry.isRegen && telemetry.speedKmh < 55.0) ? -0.35 : 1.0
        tunnelPhase += dt * dir * (0.30 + (telemetry.speedKmh / 100.0) * 1.9 + warp * 3.8 + crit * 1.5)

        let amp = warp * (crit > 0.5 ? 0.025 : 0.018)
        let sx = (sin(elapsedTime * 88.0) + cos(elapsedTime * 147.0) * 0.65) * amp
        let sy = (cos(elapsedTime * 104.0) + sin(elapsedTime * 159.0) * 0.55) * amp
        latestShakeUV = SIMD2<Float>(sx, sy)
        latestShakeDeg = sin(elapsedTime * 68.0) * warp * (crit > 0.5 ? 2.6 : 1.8)
    }

    func render(into texture: MTLTexture) {
        guard let pipeline, let commandBuffer = queue.makeCommandBuffer() else { return }
        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = texture
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].storeAction = .store
        pass.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1)
        guard let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: pass) else { return }

        let warp = telemetry.warpIntensity
        let crit: Float = telemetry.isCriticalOverlimit ? 1.0 : 0.0
        let pal = resolvePalette(theme: theme, speed: telemetry.speedKmh, warpThreshold: telemetry.warpThresholdKmh, crit: telemetry.isCriticalOverlimit)
        var uniforms = EVAGPUUniforms(
            time: elapsedTime,
            speedKmh: telemetry.speedKmh,
            warpIntensity: warp,
            tunnelPhase: tunnelPhase,
            atFieldPhase: telemetry.atFieldPhase,
            flareIntensity: telemetry.flareIntensity,
            criticalLevel: crit,
            shakeAngle: latestShakeDeg * .pi / 180.0,
            zoomPulse: 1.0 + warp * (crit > 0.5 ? 0.045 : 0.030),
            shakeOffset: latestShakeUV,
            resolution: SIMD2<Float>(Float(texture.width), Float(texture.height)),
            bgColor: pal.bg,
            primaryColor: pal.primary,
            secondaryColor: pal.secondary,
            warpColor: pal.warp,
            warpSecColor: pal.warpSec,
            atFieldColor: pal.atField
        )
        encoder.setRenderPipelineState(pipeline)
        encoder.setFragmentBytes(&uniforms, length: MemoryLayout<EVAGPUUniforms>.stride, index: 0)
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        encoder.endEncoding()
        commandBuffer.commit()
        commandBuffer.waitUntilCompleted()
    }
}

// MARK: - SpriteKit Theatrical Final Form HUD Scene (100% Audited Parity)

public final class EVAGPUHUDScene: SKScene {
    private let designSize = CGSize(width: 800, height: 480)
    private let wingsContainer = SKNode()
    private let vfxContainer   = SKNode()
    private let errorContainer = SKNode()
    private let coreContainer  = SKNode()
    private let impactRoot     = SKNode()

    // Top & Bottom Chrome
    private let headerLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private var magiBadges: [SKShapeNode] = []
    private var throttleBars: [SKShapeNode] = []

    // Left Wing
    private let batteryLabel = SKLabelNode(fontNamed: "AvenirNext-HeavyItalic")
    private let rangeLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private var batteryCells: [SKShapeNode] = []
    private let powerLabel = SKLabelNode(fontNamed: "AvenirNext-HeavyItalic")
    private let synchroWaveA = SKShapeNode()
    private let synchroWaveB = SKShapeNode()

    // Right Wing (Dynamic NAV <-> TACTICAL)
    private let rightNavGroup = SKNode()
    private let rightTacticalGroup = SKNode()
    private let navDistLabel = SKLabelNode(fontNamed: "AvenirNext-HeavyItalic")
    private let navRoadLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let songLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private var eqBars: [SKShapeNode] = []
    private let gForceLabel = SKLabelNode(fontNamed: "AvenirNext-HeavyItalic")
    private let gDotNode = SKShapeNode(circleOfRadius: 4.5)
    private let syncRateLabel = SKLabelNode(fontNamed: "AvenirNext-HeavyItalic")
    private let berserkBtnBg = SKShapeNode()
    private let berserkBtnLbl = SKLabelNode(fontNamed: "AvenirNext-HeavyItalic")
    private let gyroLockLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let tpmsLabel = SKLabelNode(fontNamed: "Menlo-Bold")

    // Gyro-Locked Core + Compass + Comet Heads + Restraint Clamps
    private let compassNode = SKNode()
    private let innerGearRing = SKShapeNode()
    private var restraintClamps: [SKNode] = []
    private var clampPistons: [SKShapeNode] = []
    private var clampBars: [SKShapeNode] = []
    private var clampGrooves: [SKShapeNode] = []
    private var arcSegments: [SKShapeNode] = []
    private let cometLeft = SKShapeNode(circleOfRadius: 5.5)
    private let cometRight = SKShapeNode(circleOfRadius: 5.5)
    private let coreOctagon = SKShapeNode()
    private let speedLabel = SKLabelNode(fontNamed: "AvenirNext-HeavyItalic")
    private let speedGhost = SKLabelNode(fontNamed: "AvenirNext-HeavyItalic")
    private let modeLabel = SKLabelNode(fontNamed: "AvenirNext-HeavyItalic")
    private let modeBg = SKShapeNode()

    // VFX: L.C.L. Bubbles, Radial Sparks, Lightning, Spatial Cracks, Bidirectional Energy Orbs
    private var lclBubbles: [(node: SKShapeNode, x: CGFloat, y0: CGFloat, spd: CGFloat)] = []
    private let sparksNode = SKShapeNode()
    private let lightningNode = SKShapeNode()
    private let spatialCracksNode = SKShapeNode()
    private let energyFlowNode = SKShapeNode()
    private let regenTagLabel = SKLabelNode(fontNamed: "Menlo-Bold")

    // >= 100 km/h Full-Screen Emergency Suite
    private var hexWarningNodes: [(root: SKNode, outer: SKShapeNode, inner: SKShapeNode, title: SKLabelNode, sub: SKLabelNode)] = []
    private var errorPopups: [(root: SKNode, basePos: CGPoint, bg: SKShapeNode, hdr: SKShapeNode, codeLbl: SKLabelNode, msgLbl: SKLabelNode, subLbl: SKLabelNode)] = []
    private let topHazardBand = SKNode()
    private let bottomHazardBand = SKNode()
    private var hazardBandLabels: [SKLabelNode] = []
    private let topChevrons = SKNode()
    private let bottomChevrons = SKNode()
    private let impactBgWhite = SKShapeNode()
    private let impactBgRed   = SKShapeNode()

    public var theme: EVAGPUTheme = .eva01Unit
    public var simulator = EVAGPUSimulator()
    public weak var metalRenderer: EVAGPUMetalRenderer?
    /// Offscreen harness drives `apply(_:time:)` itself; disable the scene's own stepping
    /// so a single render pass does not advance the HUD twice (which doubles the 2-frame impact flash away).
    public var headless = false
    /// Full-screen 2-frame manga impact flash. Great at 60 fps in the standalone demo, but
    /// on a live 25-30 fps dashboard it is a 66-80 ms full-screen strobe — disable it.
    public var impactFlashEnabled = true
    private var lastTime: TimeInterval = 0
    private var wasCritical = false
    private var impactFramesRemaining = 0

    public override func didMove(to view: SKView) {
        size = designSize
        scaleMode = .aspectFit
        backgroundColor = .clear

        for node in [wingsContainer, vfxContainer, errorContainer, coreContainer] {
            node.position = CGPoint(x: 400, y: 240)
            addChild(node)
        }

        buildTopBottomChrome()
        buildLeftWing()
        buildRightWing()
        buildVFXAndCracksLayer()
        buildHexWarningWall()
        build100KmhErrorPopups()
        buildScrollingHazardBands()
        buildGyroLockedCoreWithClamps()
        buildMangaImpactFrameOverlay()
    }

    // MARK: - Chrome & Wings

    private func buildTopBottomChrome() {
        headerLabel.fontSize = 13
        headerLabel.position = CGPoint(x: 0, y: 212)
        wingsContainer.addChild(headerLabel)

        for (idx, title) in ["M-1", "B-2", "C-3"].enumerated() {
            let box = SKShapeNode(rectOf: CGSize(width: 36, height: 20), cornerRadius: 3)
            box.position = CGPoint(x: -335 + CGFloat(idx) * 44, y: 214)
            box.lineWidth = 1.5
            let lbl = SKLabelNode(fontNamed: "Menlo-Bold")
            lbl.text = title
            lbl.fontSize = 9
            lbl.verticalAlignmentMode = .center
            box.addChild(lbl)
            wingsContainer.addChild(box)
            magiBadges.append(box)
        }

        for i in 0..<36 {
            let bar = SKShapeNode(rectOf: CGSize(width: 16, height: 18), cornerRadius: 2)
            bar.position = CGPoint(x: -350 + CGFloat(i) * 20, y: -214)
            bar.strokeColor = .clear
            wingsContainer.addChild(bar)
            throttleBars.append(bar)
        }
    }

    private func buildLeftWing() {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: -386, y: 156))
        p.addLine(to: CGPoint(x: -196, y: 136))
        p.addLine(to: CGPoint(x: -196, y: -136))
        p.addLine(to: CGPoint(x: -386, y: -156))
        p.closeSubpath()

        let panel = SKShapeNode(path: p)
        panel.fillColor = SKColor(white: 0.04, alpha: 0.78)
        panel.strokeColor = SKColor(white: 1.0, alpha: 0.25)
        panel.lineWidth = 1.5
        wingsContainer.addChild(panel)

        let batHdr = SKLabelNode(fontNamed: "Menlo-Bold")
        batHdr.text = "主電源：内部 INTERNAL"
        batHdr.fontSize = 9
        batHdr.horizontalAlignmentMode = .left
        batHdr.position = CGPoint(x: -368, y: 126)
        wingsContainer.addChild(batHdr)

        batteryLabel.fontSize = 34
        batteryLabel.horizontalAlignmentMode = .left
        batteryLabel.position = CGPoint(x: -368, y: 88)
        wingsContainer.addChild(batteryLabel)

        let rngTitle = SKLabelNode(fontNamed: "Menlo-Bold")
        rngTitle.text = "活動限界"
        rngTitle.fontSize = 9
        rngTitle.horizontalAlignmentMode = .left
        rngTitle.position = CGPoint(x: -278, y: 108)
        wingsContainer.addChild(rngTitle)

        rangeLabel.fontSize = 14
        rangeLabel.horizontalAlignmentMode = .left
        rangeLabel.position = CGPoint(x: -278, y: 90)
        wingsContainer.addChild(rangeLabel)

        // 10 Segmented Rounded Battery Cells
        for i in 0..<10 {
            let cell = SKShapeNode(rectOf: CGSize(width: 12, height: 18), cornerRadius: 2)
            cell.position = CGPoint(x: -362 + CGFloat(i) * 16.5, y: 62)
            cell.strokeColor = .clear
            wingsContainer.addChild(cell)
            batteryCells.append(cell)
        }

        let synHdr = SKLabelNode(fontNamed: "Menlo-Bold")
        synHdr.text = "シンクロ波形 SYNCHRO"
        synHdr.fontSize = 9
        synHdr.horizontalAlignmentMode = .left
        synHdr.position = CGPoint(x: -368, y: 32)
        wingsContainer.addChild(synHdr)

        powerLabel.fontSize = 24
        powerLabel.horizontalAlignmentMode = .left
        powerLabel.position = CGPoint(x: -368, y: 4)
        wingsContainer.addChild(powerLabel)

        tpmsLabel.fontSize = 11
        tpmsLabel.horizontalAlignmentMode = .left
        tpmsLabel.fontColor = SKColor(white: 0.72, alpha: 1)
        tpmsLabel.position = CGPoint(x: -368, y: -132)
        tpmsLabel.isHidden = true
        wingsContainer.addChild(tpmsLabel)

        // Framed Synchro Oscilloscope Box
        let scopeBox = SKShapeNode(rectOf: CGSize(width: 162, height: 92), cornerRadius: 4)
        scopeBox.position = CGPoint(x: -288, y: -64)
        scopeBox.fillColor = SKColor(white: 0.02, alpha: 0.85)
        scopeBox.strokeColor = SKColor(white: 1.0, alpha: 0.20)
        scopeBox.lineWidth = 1.0
        wingsContainer.addChild(scopeBox)

        synchroWaveA.lineWidth = 2.2
        synchroWaveB.lineWidth = 2.0
        wingsContainer.addChild(synchroWaveB)
        wingsContainer.addChild(synchroWaveA)
    }

    private func buildRightWing() {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: 196, y: 136))
        p.addLine(to: CGPoint(x: 386, y: 156))
        p.addLine(to: CGPoint(x: 386, y: -156))
        p.addLine(to: CGPoint(x: 196, y: -136))
        p.closeSubpath()

        let panel = SKShapeNode(path: p)
        panel.fillColor = SKColor(white: 0.04, alpha: 0.78)
        panel.strokeColor = SKColor(white: 1.0, alpha: 0.25)
        panel.lineWidth = 1.5
        wingsContainer.addChild(panel)

        // Sub-group 1: NERV-NAVI + 14 Live Audio Equalizer Bars
        let navHdr = SKLabelNode(fontNamed: "Menlo-Bold")
        navHdr.text = "経路案内 NERV-NAVI"
        navHdr.fontSize = 9
        navHdr.horizontalAlignmentMode = .left
        navHdr.position = CGPoint(x: 214, y: 126)
        rightNavGroup.addChild(navHdr)

        // Turn Arrow Box
        let arrBox = SKShapeNode(rectOf: CGSize(width: 66, height: 66), cornerRadius: 8)
        arrBox.position = CGPoint(x: 248, y: 78)
        arrBox.fillColor = SKColor(white: 1.0, alpha: 0.06)
        arrBox.strokeColor = SKColor(white: 1.0, alpha: 0.35)
        let arrPath = CGMutablePath()
        arrPath.move(to: CGPoint(x: -10, y: -18)); arrPath.addLine(to: CGPoint(x: -10, y: 6))
        arrPath.addLine(to: CGPoint(x: 14, y: 6))
        let arrLine = SKShapeNode(path: arrPath)
        arrLine.strokeColor = .white; arrLine.lineWidth = 6
        arrBox.addChild(arrLine)
        rightNavGroup.addChild(arrBox)

        navDistLabel.fontSize = 26
        navDistLabel.horizontalAlignmentMode = .left
        navDistLabel.position = CGPoint(x: 292, y: 82)
        rightNavGroup.addChild(navDistLabel)

        navRoadLabel.fontSize = 10
        navRoadLabel.horizontalAlignmentMode = .left
        navRoadLabel.position = CGPoint(x: 214, y: 24)
        rightNavGroup.addChild(navRoadLabel)

        songLabel.fontSize = 8.5
        songLabel.fontColor = SKColor(white: 0.72, alpha: 1.0)
        songLabel.horizontalAlignmentMode = .left
        songLabel.position = CGPoint(x: 214, y: -14)
        rightNavGroup.addChild(songLabel)

        // 14 Live Audio Equalizer Bars
        for bi in 0..<14 {
            let bar = SKShapeNode(rectOf: CGSize(width: 7, height: 40), cornerRadius: 2)
            bar.position = CGPoint(x: 218 + CGFloat(bi) * 11.5, y: -92)
            bar.strokeColor = .clear
            rightNavGroup.addChild(bar)
            eqBars.append(bar)
        }
        wingsContainer.addChild(rightNavGroup)

        // Sub-group 2: Concentric Octagonal A.T. Field Target Lock + G-Force + SYNC RATE + BERSERK
        let tacHdr = SKLabelNode(fontNamed: "Menlo-Bold")
        tacHdr.text = "A.T. 領域 TARGET LOCK"
        tacHdr.fontSize = 9
        tacHdr.horizontalAlignmentMode = .left
        tacHdr.position = CGPoint(x: 214, y: 126)
        rightTacticalGroup.addChild(tacHdr)

        // 3 Concentric Octagonal Target Rings + Crosshair
        let radarCenter = CGPoint(x: 254, y: 72)
        for rad in [38.0, 24.0, 11.0] {
            let oct = SKShapeNode(path: makeOctagonPath(radius: CGFloat(rad)))
            oct.position = radarCenter
            oct.strokeColor = SKColor(white: 1.0, alpha: 0.35)
            oct.lineWidth = 1.2
            rightTacticalGroup.addChild(oct)
        }
        gDotNode.fillColor = .white
        gDotNode.strokeColor = .red
        gDotNode.lineWidth = 1.5
        gDotNode.position = radarCenter
        rightTacticalGroup.addChild(gDotNode)

        gForceLabel.fontSize = 26
        gForceLabel.horizontalAlignmentMode = .left
        gForceLabel.position = CGPoint(x: 304, y: 74)
        rightTacticalGroup.addChild(gForceLabel)

        let srHdr = SKLabelNode(fontNamed: "Menlo-Bold")
        srHdr.text = "シンクロ率 SYNC RATE"
        srHdr.fontSize = 9
        srHdr.horizontalAlignmentMode = .left
        srHdr.position = CGPoint(x: 214, y: 14)
        rightTacticalGroup.addChild(srHdr)

        syncRateLabel.fontSize = 26
        syncRateLabel.horizontalAlignmentMode = .left
        syncRateLabel.position = CGPoint(x: 214, y: -16)
        rightTacticalGroup.addChild(syncRateLabel)

        berserkBtnBg.path = CGPath(roundedRect: CGRect(x: 214, y: -88, width: 156, height: 42),
                                   cornerWidth: 6, cornerHeight: 6, transform: nil)
        berserkBtnBg.lineWidth = 2.0
        rightTacticalGroup.addChild(berserkBtnBg)

        berserkBtnLbl.fontSize = 15
        berserkBtnLbl.verticalAlignmentMode = .center
        berserkBtnLbl.position = CGPoint(x: 292, y: -67)
        rightTacticalGroup.addChild(berserkBtnLbl)

        gyroLockLabel.text = "● GYRO-LOCK 防振固定"
        gyroLockLabel.fontSize = 9
        gyroLockLabel.horizontalAlignmentMode = .left
        gyroLockLabel.position = CGPoint(x: 214, y: -114)
        rightTacticalGroup.addChild(gyroLockLabel)

        wingsContainer.addChild(rightTacticalGroup)
    }

    // MARK: - VFX, L.C.L. Bubbles, Radial Sparks, Spatial Cracks, Hex Warning Wall & Error Flood

    private func buildVFXAndCracksLayer() {
        // 24 Rising L.C.L. Ambient Micro-Bubbles (cruise)
        for i in 0..<24 {
            let r = CGFloat(1.8 + Double(i % 4) * 0.8)
            let b = SKShapeNode(circleOfRadius: r)
            b.strokeColor = .clear
            let x = CGFloat(-360 + (i * 31) % 720)
            let y0 = CGFloat(-220 + (i * 53) % 440)
            let spd = CGFloat(24.0 + Double(i % 5) * 14.0)
            vfxContainer.addChild(b)
            lclBubbles.append((b, x, y0, spd))
        }

        sparksNode.lineWidth = 1.8
        sparksNode.glowWidth = 2.5
        vfxContainer.addChild(sparksNode)

        lightningNode.lineWidth = 2.2
        lightningNode.glowWidth = 4.0
        vfxContainer.addChild(lightningNode)

        // Procedural Branching Spatial Shatter Cracks (>=100 km/h)
        let crackPath = CGMutablePath()
        let branches: [[CGPoint]] = [
            [CGPoint(x: -400, y: 170), CGPoint(x: -340, y: 145), CGPoint(x: -285, y: 158), CGPoint(x: -230, y: 120)],
            [CGPoint(x: -400, y: -140), CGPoint(x: -330, y: -115), CGPoint(x: -275, y: -135), CGPoint(x: -220, y: -95)],
            [CGPoint(x: 400, y: 165), CGPoint(x: 335, y: 138), CGPoint(x: 280, y: 150), CGPoint(x: 225, y: 112)],
            [CGPoint(x: 400, y: -145), CGPoint(x: 330, y: -120), CGPoint(x: 272, y: -138), CGPoint(x: 218, y: -92)],
            [CGPoint(x: -180, y: 240), CGPoint(x: -162, y: 185), CGPoint(x: -145, y: 145)],
            [CGPoint(x: 180, y: 240), CGPoint(x: 164, y: 185), CGPoint(x: 142, y: 145)],
        ]
        for segs in branches {
            for (i, pt) in segs.enumerated() {
                if i == 0 { crackPath.move(to: pt) } else { crackPath.addLine(to: pt) }
            }
        }
        spatialCracksNode.path = crackPath
        spatialCracksNode.strokeColor = SKColor(red: 1.0, green: 0.12, blue: 0.28, alpha: 0.92)
        spatialCracksNode.lineWidth = 2.5
        spatialCracksNode.glowWidth = 4.5
        spatialCracksNode.isHidden = true
        vfxContainer.addChild(spatialCracksNode)

        energyFlowNode.lineWidth = 3.0
        energyFlowNode.glowWidth = 3.0
        vfxContainer.addChild(energyFlowNode)

        regenTagLabel.text = "<< REGEN <<"
        regenTagLabel.fontSize = 10
        regenTagLabel.fontColor = SKColor(red: 0.22, green: 1.0, blue: 0.08, alpha: 1.0)
        regenTagLabel.position = CGPoint(x: -155, y: 42)
        regenTagLabel.isHidden = true
        vfxContainer.addChild(regenTagLabel)
    }

    private func makeHexPath(radius: CGFloat) -> CGPath {
        let p = CGMutablePath()
        for k in 0..<6 {
            let rad = CGFloat(k) * .pi / 3.0
            let pt = CGPoint(x: cos(rad) * radius, y: sin(rad) * radius)
            if k == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }

    private func makeOctagonPath(radius: CGFloat) -> CGPath {
        let p = CGMutablePath()
        for k in 0..<8 {
            let rad = (CGFloat(k) * 45.0 + 22.5) * .pi / 180.0
            let pt = CGPoint(x: cos(rad) * radius, y: sin(rad) * radius)
            if k == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }

    private func buildHexWarningWall() {
        let positions: [CGPoint] = [
            CGPoint(x: -340, y:  162), CGPoint(x: -262, y:  180), CGPoint(x: -302, y:  106),
            CGPoint(x: -352, y:   42), CGPoint(x: -266, y:   42), CGPoint(x: -328, y:  -28),
            CGPoint(x: -258, y:  -98), CGPoint(x: -338, y: -158),
            CGPoint(x:  340, y:  162), CGPoint(x:  262, y:  180), CGPoint(x:  302, y:  106),
            CGPoint(x:  352, y:   42), CGPoint(x:  266, y:   42), CGPoint(x:  328, y:  -28),
            CGPoint(x:  258, y:  -98), CGPoint(x:  338, y: -158),
        ]
        let outerHex = makeHexPath(radius: 38)
        let innerHex = makeHexPath(radius: 33)

        for pos in positions {
            let root = SKNode()
            root.position = pos
            let outer = SKShapeNode(path: outerHex); outer.lineWidth = 2.0; root.addChild(outer)
            let inner = SKShapeNode(path: innerHex); inner.fillColor = .clear; inner.lineWidth = 1.2; root.addChild(inner)

            let title = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            title.text = "警告"; title.fontSize = 18; title.verticalAlignmentMode = .center
            title.position = CGPoint(x: 0, y: 6); root.addChild(title)

            let sub = SKLabelNode(fontNamed: "Menlo-Bold")
            sub.text = "WARNING"; sub.fontSize = 8; sub.verticalAlignmentMode = .center
            sub.position = CGPoint(x: 0, y: -12); root.addChild(sub)

            root.isHidden = true
            errorContainer.addChild(root)
            hexWarningNodes.append((root, outer, inner, title, sub))
        }
    }

    private func build100KmhErrorPopups() {
        let specs: [(CGPoint, String, String, String)] = [
            (CGPoint(x: -272, y: 150), "ERR_0x100 // OVERLIMIT", "速度限界超過 !!",   "VELOCITY > 100 KM/H // ABORT"),
            (CGPoint(x:  272, y: 150), "MAGI // CASPER-3",       "制御不能 ERROR",    "ALL LIMITERS RELEASED [777]"),
            (CGPoint(x: -252, y:  62), "SYNCHRO // OVERFLOW",    "神経接続 400%超",   "PILOT SYNC CRITICAL // DANGER"),
            (CGPoint(x:  252, y:  62), "NERV // ACCESS DENIED",  "緊急停止 拒絶 !!",  "EMERGENCY BRAKE OVERRIDDEN"),
            (CGPoint(x: -272, y: -88), "A.T.FIELD // COLLAPSE",  "絶対領域 臨界突破", "A.T. FIELD PHASE INVERTED"),
            (CGPoint(x:  272, y: -88), "L.C.L. // THERMAL MAX",  "出力暴走 BERSERK",  "MOTOR CORE +11.4kW OVERDRIVE"),
            (CGPoint(x: -255, y: -162),"MAGI // MELCHIOR-1",     "システム 異常停止", "FATAL EXCEPTION: CODE 01-RED"),
            (CGPoint(x:  255, y: -162),"ENTRY PLUG // LOCKED",   "強制排出 不能 !!",  "EJECTION SYSTEM OFFLINE"),
        ]
        for (pos, code, msg, sub) in specs {
            let root = SKNode()
            root.position = pos
            let bg = SKShapeNode(rectOf: CGSize(width: 226, height: 68)); bg.lineWidth = 2.0; root.addChild(bg)
            let hdr = SKShapeNode(rectOf: CGSize(width: 226, height: 18)); hdr.position = CGPoint(x: 0, y: 25); hdr.strokeColor = .clear; root.addChild(hdr)

            let cLbl = SKLabelNode(fontNamed: "Menlo-Bold")
            cLbl.text = "■ \(code)   [X]"; cLbl.fontSize = 8.0; cLbl.position = CGPoint(x: 0, y: 21); root.addChild(cLbl)

            let mLbl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            mLbl.text = msg; mLbl.fontSize = 15; mLbl.position = CGPoint(x: 0, y: -6); root.addChild(mLbl)

            let sLbl = SKLabelNode(fontNamed: "Menlo-Bold")
            sLbl.text = sub; sLbl.fontSize = 7.5; sLbl.position = CGPoint(x: 0, y: -24); root.addChild(sLbl)

            root.isHidden = true
            errorContainer.addChild(root)
            errorPopups.append((root, pos, bg, hdr, cLbl, mLbl, sLbl))
        }
    }

    private func buildScrollingHazardBands() {
        for (band, chevNode, yPos) in [(topHazardBand, topChevrons, CGFloat(229)), (bottomHazardBand, bottomChevrons, CGFloat(-229))] {
            band.position = CGPoint(x: 0, y: yPos)
            let strip = SKShapeNode(rectOf: CGSize(width: 840, height: 22))
            strip.fillColor = SKColor(red: 1.0, green: 0.06, blue: 0.14, alpha: 0.96)
            strip.strokeColor = .clear
            band.addChild(strip)

            for i in -18...18 {
                let p = CGMutablePath()
                let x = CGFloat(i) * 32.0
                p.move(to: CGPoint(x: x, y: -11)); p.addLine(to: CGPoint(x: x + 14, y: -11))
                p.addLine(to: CGPoint(x: x + 28, y: 11)); p.addLine(to: CGPoint(x: x + 14, y: 11))
                p.closeSubpath()
                let chev = SKShapeNode(path: p)
                chev.fillColor = .black; chev.strokeColor = .clear
                chevNode.addChild(chev)
            }
            band.addChild(chevNode)

            let pill = SKShapeNode(rectOf: CGSize(width: 520, height: 18))
            pill.fillColor = .black; pill.strokeColor = .white; pill.lineWidth = 1.0
            band.addChild(pill)

            let txt = SKLabelNode(fontNamed: "Menlo-Bold")
            txt.text = "⚠ 緊急警告 EMERGENCY // 速度限界超過 > 100 KM/H // 制御不能 ⚠"
            txt.fontSize = 10; txt.fontColor = SKColor(red: 1.0, green: 0.12, blue: 0.22, alpha: 1.0)
            txt.verticalAlignmentMode = .center
            band.addChild(txt)
            hazardBandLabels.append(txt)

            band.isHidden = true
            errorContainer.addChild(band)
        }
    }

    // MARK: - Gyro-Locked Core + 60-Tick Compass + Comet Heads + Restraint Clamps

    private func buildGyroLockedCoreWithClamps() {
        // 60-Tick Precision Rotating Compass Ring
        for k in 0..<60 {
            let ang = CGFloat(k) * 6.0 * .pi / 180.0
            let major = (k % 5 == 0)
            let p = CGMutablePath()
            p.move(to: CGPoint(x: cos(ang) * (major ? 154 : 158), y: sin(ang) * (major ? 154 : 158)))
            p.addLine(to: CGPoint(x: cos(ang) * 165, y: sin(ang) * 165))
            let tick = SKShapeNode(path: p)
            tick.strokeColor = SKColor(white: 1.0, alpha: major ? 0.80 : 0.28)
            tick.lineWidth = major ? 2.0 : 1.0
            compassNode.addChild(tick)
        }
        coreContainer.addChild(compassNode)

        innerGearRing.path = CGPath(ellipseIn: CGRect(x: -124, y: -124, width: 248, height: 248), transform: nil)
        innerGearRing.strokeColor = SKColor(red: 0.22, green: 1.0, blue: 0.08, alpha: 0.85)
        innerGearRing.lineWidth = 3.0; innerGearRing.alpha = 0.0
        coreContainer.addChild(innerGearRing)

        for deg in [45.0, 135.0, 225.0, 315.0] {
            let piston = SKShapeNode(); piston.lineWidth = 3.0; coreContainer.addChild(piston); clampPistons.append(piston)

            // Trapezoid jaw: wide on the outer edge, tapered toward the core,
            // with a recessed groove + always-lit energy bar in the middle.
            let jaw = CGMutablePath()
            jaw.move(to: CGPoint(x: -23, y: -8))
            jaw.addLine(to: CGPoint(x: 23, y: -8))
            jaw.addLine(to: CGPoint(x: 16, y: 8))
            jaw.addLine(to: CGPoint(x: -16, y: 8))
            jaw.closeSubpath()
            let clamp = SKShapeNode(path: jaw)
            clamp.fillColor = SKColor(red: 0.12, green: 0.08, blue: 0.18, alpha: 0.96)
            clamp.strokeColor = SKColor(white: 0.85, alpha: 0.95); clamp.lineWidth = 1.8
            clamp.zRotation = CGFloat((deg + 90.0) * .pi / 180.0)

            let groove = SKShapeNode(rectOf: CGSize(width: 33, height: 9), cornerRadius: 1.5)
            groove.fillColor = SKColor(white: 0.02, alpha: 0.88)
            groove.strokeColor = SKColor(white: 0.55, alpha: 0.32); groove.lineWidth = 0.8
            clamp.addChild(groove); clampGrooves.append(groove)

            let bar = SKShapeNode(rectOf: CGSize(width: 29, height: 4.5), cornerRadius: 1.2)
            bar.strokeColor = .clear
            bar.fillColor = SKColor(red: 0.22, green: 1.0, blue: 0.08, alpha: 1.0)
            bar.glowWidth = 2.5
            clamp.addChild(bar); clampBars.append(bar)

            coreContainer.addChild(clamp); restraintClamps.append(clamp)
        }

        for i in 0..<24 {
            let frac = CGFloat(i) / 24.0
            let a1 = (232.0 - frac * 104.0) * .pi / 180.0
            let a0 = a1 - (3.0 * .pi / 180.0)
            for side in [-1.0, 1.0] {
                let s = side < 0 ? a0 : (.pi - a1)
                let e = side < 0 ? a1 : (.pi - a0)
                let p = CGMutablePath()
                p.addArc(center: .zero, radius: 142, startAngle: s, endAngle: e, clockwise: false)
                p.addArc(center: .zero, radius: 126, startAngle: e, endAngle: s, clockwise: true)
                p.closeSubpath()
                let seg = SKShapeNode(path: p); seg.strokeColor = .clear
                coreContainer.addChild(seg); arcSegments.append(seg)
            }
        }

        // 2 Glowing Plasma Comet Heads tracking leading tips of both arcs
        for comet in [cometLeft, cometRight] {
            comet.fillColor = .white; comet.glowWidth = 6.0; comet.strokeColor = .clear
            coreContainer.addChild(comet)
        }

        coreOctagon.path = makeOctagonPath(radius: 116)
        coreOctagon.fillColor = SKColor(white: 0.03, alpha: 0.90)
        coreOctagon.lineWidth = 2.5
        coreContainer.addChild(coreOctagon)

        speedGhost.fontSize = 114; speedGhost.verticalAlignmentMode = .center; speedGhost.position = CGPoint(x: 0, y: 10)
        coreContainer.addChild(speedGhost)
        speedLabel.fontSize = 114; speedLabel.fontColor = .white; speedLabel.verticalAlignmentMode = .center; speedLabel.position = CGPoint(x: 0, y: 10)
        coreContainer.addChild(speedLabel)

        let unit = SKLabelNode(fontNamed: "Menlo-Bold"); unit.text = "KM/H"; unit.fontSize = 14; unit.position = CGPoint(x: 0, y: -58)
        coreContainer.addChild(unit)

        modeBg.path = CGPath(roundedRect: CGRect(x: -96, y: -138, width: 192, height: 30), cornerWidth: 6, cornerHeight: 6, transform: nil)
        modeBg.lineWidth = 2.0; coreContainer.addChild(modeBg)
        modeLabel.fontSize = 14; modeLabel.verticalAlignmentMode = .center; modeLabel.position = CGPoint(x: 0, y: -123)
        coreContainer.addChild(modeLabel)
    }

    private func buildMangaImpactFrameOverlay() {
        impactRoot.position = CGPoint(x: 400, y: 240); impactRoot.zPosition = 999
        let bgRect = CGPath(rect: CGRect(x: -400, y: -240, width: 800, height: 480), transform: nil)
        impactBgWhite.path = bgRect; impactBgWhite.fillColor = .white; impactBgWhite.strokeColor = .clear; impactRoot.addChild(impactBgWhite)
        impactBgRed.path = bgRect; impactBgRed.fillColor = SKColor(red: 1.0, green: 0.04, blue: 0.14, alpha: 1.0); impactBgRed.strokeColor = .clear; impactRoot.addChild(impactBgRed)

        let spikesPath = CGMutablePath()
        for k in 0..<72 {
            let ang = CGFloat(k) * (2.0 * .pi / 72.0)
            let rIn: CGFloat = (k % 2 == 0) ? 135 : 175
            spikesPath.move(to: CGPoint(x: cos(ang) * rIn, y: sin(ang) * rIn))
            spikesPath.addLine(to: CGPoint(x: cos(ang - 0.03) * 520, y: sin(ang - 0.03) * 520))
            spikesPath.addLine(to: CGPoint(x: cos(ang + 0.03) * 520, y: sin(ang + 0.03) * 520))
            spikesPath.closeSubpath()
        }
        let spikes = SKShapeNode(path: spikesPath); spikes.fillColor = .black; spikes.strokeColor = .clear; impactRoot.addChild(spikes)

        let centerOct = SKShapeNode(path: makeOctagonPath(radius: 120))
        centerOct.fillColor = .black; centerOct.strokeColor = SKColor(red: 1.0, green: 0.06, blue: 0.16, alpha: 1.0); centerOct.lineWidth = 6.0
        impactRoot.addChild(centerOct)

        let big100 = SKLabelNode(fontNamed: "AvenirNext-HeavyItalic")
        big100.text = "100"; big100.fontSize = 112; big100.fontColor = .white; big100.verticalAlignmentMode = .center
        impactRoot.addChild(big100)

        let tag = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        tag.text = "限界突破 // OVERLIMIT"; tag.fontSize = 20; tag.fontColor = SKColor(red: 1.0, green: 0.08, blue: 0.20, alpha: 1.0)
        tag.position = CGPoint(x: 0, y: -158); impactRoot.addChild(tag)

        impactRoot.isHidden = true
        addChild(impactRoot)
    }

    // MARK: - Frame Update Loop

    public override func update(_ currentTime: TimeInterval) {
        guard !headless else { return }
        let dt: Float = lastTime == 0 ? 1.0 / 60.0 : Float(min(currentTime - lastTime, 0.05))
        lastTime = currentTime
        let tel = simulator.step(dt: dt)
        metalRenderer?.theme = theme
        metalRenderer?.telemetry = tel
        apply(tel, time: Float(currentTime))
    }

    /// Reflows the 800x480 v11 composition into the Ninebot 5-inch safe area:
    /// the native status bar occupies y 0..48 and the floating card covers
    /// x 616..844 / y 48..268. The right wing would otherwise be hidden behind it.
    public func applyFiveInchSafeArea() {
        headerLabel.position = CGPoint(x: 0, y: 186)
        rightNavGroup.setScale(0.68)
        rightNavGroup.position = CGPoint(x: 132.0, y: -134.0)
        rightTacticalGroup.setScale(0.68)
        rightTacticalGroup.position = CGPoint(x: 132.0, y: -134.0)
    }

    func apply(_ t: EVAGPUTelemetry, time: Float) {
        let warp = t.warpIntensity
        let crit = t.isCriticalOverlimit
        let pal = resolvePalette(theme: theme, speed: t.speedKmh, warpThreshold: t.warpThresholdKmh, crit: t.isCriticalOverlimit)

        // 2-Frame Anime Impact Frame
        if impactFlashEnabled && crit && !wasCritical { impactFramesRemaining = 2 }
        wasCritical = crit
        if impactFramesRemaining > 0 {
            impactRoot.isHidden = false
            impactBgWhite.isHidden = (impactFramesRemaining != 2)
            impactBgRed.isHidden   = (impactFramesRemaining != 1)
            impactFramesRemaining -= 1
        } else {
            impactRoot.isHidden = true
        }

        // Layered Vibration
        let sx = CGFloat(metalRenderer?.latestShakeUV.x ?? 0) * 800.0 * 0.42
        let sy = CGFloat(metalRenderer?.latestShakeUV.y ?? 0) * 480.0 * 0.42
        let deg = CGFloat(metalRenderer?.latestShakeDeg ?? 0) * 0.30
        wingsContainer.position = CGPoint(x: 400 + sx, y: 240 + sy)
        wingsContainer.zRotation = deg * .pi / 180.0
        errorContainer.position = CGPoint(x: 400 + sx * 1.3, y: 240 + sy * 1.3)

        let trem: Float = crit ? 1.8 : 1.2
        coreContainer.position = CGPoint(x: 400 + CGFloat(sin(time * 95) * warp * trem),
                                         y: 240 + CGFloat(cos(time * 113) * warp * trem))
        compassNode.zRotation = -CGFloat(time * (0.4 + t.speedKmh * 0.035))

        // Restraint Clamps + Pistons
        let deploy = min(1.0, warp * 1.45)
        innerGearRing.alpha = CGFloat(deploy * 0.9)
        innerGearRing.zRotation = CGFloat(time * 1.4)
        for (idx, degAngle) in [45.0, 135.0, 225.0, 315.0].enumerated() {
            let rad = CGFloat(degAngle * .pi / 180.0)
            let dist = CGFloat(122.0 + deploy * 32.0)
            let target = CGPoint(x: cos(rad) * dist, y: sin(rad) * dist)
            restraintClamps[idx].position = target
            let pp = CGMutablePath()
            if deploy > 0.05 { pp.move(to: CGPoint(x: cos(rad) * 110, y: sin(rad) * 110)); pp.addLine(to: target) }
            clampPistons[idx].path = pp; clampPistons[idx].strokeColor = crit ? pal.primarySK : pal.secondarySK
        }

        // Jaw energy bars: short charge at cruise, full bar above 45 km/h, 12 Hz red strobe when critical.
        for (idx, bar) in clampBars.enumerated() {
            bar.xScale = CGFloat(0.55 + 0.45 * deploy)
            let pulse: Float = crit
                ? (0.72 + 0.28 * sin(time * 70.0 + Float(idx) * 1.3))
                : (0.82 + 0.18 * sin(time * 9.0 + Float(idx) * 0.8))
            bar.alpha = CGFloat(pulse)
            bar.fillColor = crit ? pal.primarySK : pal.secondarySK
            clampGrooves[idx].strokeColor = (crit ? pal.primarySK : pal.secondarySK).withAlphaComponent(0.45)
        }

        // Header, MAGI & Core
        headerLabel.text = pal.headerTitle
        headerLabel.fontColor = warp > 0.1 ? pal.primarySK : .white
        coreOctagon.strokeColor = pal.primarySK
        for badge in magiBadges {
            let c = warp > 0.05 ? pal.primarySK : pal.secondarySK
            badge.strokeColor = c; badge.fillColor = c.withAlphaComponent(0.18)
        }

        let spdInt = Int(round(t.speedKmh))
        let spdStr = spdInt >= 100 ? "\(spdInt)" : String(format: "%02d", spdInt)
        speedLabel.text = spdStr; speedGhost.text = spdStr
        speedLabel.fontSize = spdInt >= 100 ? 98 : 116; speedGhost.fontSize = speedLabel.fontSize
        speedGhost.fontColor = pal.primarySK.withAlphaComponent(0.75)
        speedGhost.position = CGPoint(x: CGFloat(2 + warp * 5 * sin(time * 48)), y: 10)

        modeLabel.text = pal.modeBadge
        modeBg.strokeColor = pal.primarySK
        modeBg.fillColor = warp > 0.05 ? pal.primarySK : pal.bgPanelSK
        modeLabel.fontColor = warp > 0.05 ? .black : .white

        // Left Wing: Battery Cells + Synchro Waves
        batteryLabel.text = "\(t.batteryPercent)%"
        rangeLabel.text = String(format: "%.1fK", t.rangeKm); rangeLabel.fontColor = pal.primarySK
        let activeBat = Int(round(Float(t.batteryPercent) / 10.0))
        for (i, cell) in batteryCells.enumerated() {
            cell.fillColor = i < activeBat ? (i >= 7 ? pal.secondarySK : pal.primarySK) : SKColor(white: 1.0, alpha: 0.10)
        }
        powerLabel.text = String(format: "%+.1f kW", t.powerKw)
        updateSynchroWaves(time: time, warp: warp, pal: pal)

        // Right Wing: Dynamic NAV (14 EQ Bars) <-> TACTICAL (G-Radar + SYNC + GYRO-LOCK)
        rightNavGroup.isHidden = t.isTacticalRightSlot
        rightTacticalGroup.isHidden = !t.isTacticalRightSlot
        navDistLabel.text = "\(t.navDistM)m"
        navRoadLabel.text = pal.roadLabel; songLabel.text = pal.songTitle
        for (bi, bar) in eqBars.enumerated() {
            let scaleY = CGFloat(0.25 + 0.75 * (0.5 + 0.5 * sin(Double(time) * 9.5 + Double(bi) * 0.85)))
            bar.yScale = scaleY
            bar.fillColor = (bi % 3 == 0) ? pal.secondarySK : pal.primarySK
        }

        gForceLabel.text = String(format: "%.1fG", abs(t.accelG))
        let gy = max(-30.0, min(30.0, Double(t.accelG) * 11.0))
        gDotNode.position = CGPoint(x: 254.0 + sin(Double(time) * 20) * Double(warp) * 4.0, y: 72.0 - gy)
        syncRateLabel.text = String(format: "%.1f%%", t.syncRate)
        syncRateLabel.fontColor = warp > 0.4 ? pal.secondarySK : .white
        berserkBtnLbl.text = pal.overdriveButton
        berserkBtnBg.strokeColor = pal.primarySK
        berserkBtnBg.fillColor = warp > 0.05 ? pal.primarySK : pal.bgPanelSK
        berserkBtnLbl.fontColor = warp > 0.05 ? .black : .white
        gyroLockLabel.fontColor = warp > 0.05 ? .white : SKColor(white: 0.65, alpha: 1)

        // Compact frameless TPMS (Spec v3.2): only when real samples exist.
        tpmsLabel.text = t.tpmsText
        tpmsLabel.isHidden = t.tpmsText.isEmpty

        // VFX: L.C.L. Bubbles, Sparks, Lightning, Spatial Cracks & REGEN Backflow
        spatialCracksNode.isHidden = !crit
        updateVFX(t: t, time: time, pal: pal)

        // >= 100 km/h: Continuously Scrolling Hazard Bands + 16 Flashing Hexes + 8 Alternating Jittering Popups
        topHazardBand.isHidden = !crit; bottomHazardBand.isHidden = !crit
        if crit {
            let thr = Int(round(Double(t.criticalThresholdKmh)))
            for lbl in hazardBandLabels {
                lbl.text = "⚠ 緊急警告 EMERGENCY // 速度限界超過 > \(thr) KM/H // 制御不能 ⚠"
            }
            let scroll = CGFloat((time * 220.0).truncatingRemainder(dividingBy: 32.0))
            topChevrons.position.x = -scroll
            bottomChevrons.position.x = scroll
        }

        let red = SKColor(red: 1.0, green: 0.06, blue: 0.14, alpha: 0.92)
        let dark = SKColor(red: 0.06, green: 0.01, blue: 0.02, alpha: 0.90)
        let tickFlash = Int(time * 10.0)

        let visibleHex = crit ? min(hexWarningNodes.count, Int(4 + t.criticalElapsed * 32)) : 0
        for (i, item) in hexWarningNodes.enumerated() {
            item.root.isHidden = (i >= visibleHex)
            if !item.root.isHidden {
                let inv = ((i + tickFlash) % 2 == 0)
                item.outer.fillColor = inv ? red : dark; item.outer.strokeColor = inv ? .white : red
                item.inner.strokeColor = inv ? .black : red
                item.title.fontColor = inv ? .black : red; item.sub.fontColor = inv ? .black : red
            }
        }

        let visiblePopups = crit ? min(errorPopups.count, Int(2 + t.criticalElapsed * 14)) : 0
        for (i, p) in errorPopups.enumerated() {
            p.root.isHidden = (i >= visiblePopups)
            if !p.root.isHidden {
                let inv = ((i + Int(time * 8.0)) % 3 == 0)
                p.bg.fillColor = inv ? red : dark; p.bg.strokeColor = inv ? .white : red
                p.hdr.fillColor = inv ? .black : red; p.codeLbl.fontColor = inv ? red : .black
                p.msgLbl.fontColor = inv ? .black : red; p.subLbl.fontColor = inv ? .black : .white
                let jx = CGFloat(sin(time * 45.0 + Float(i) * 2.1) * 3.0)
                let jy = CGFloat(cos(time * 52.0 + Float(i) * 1.7) * 2.5)
                p.root.position = CGPoint(x: p.basePos.x + jx, y: p.basePos.y + jy)
            }
        }

        // Climbing Energy Arcs + 2 Plasma Comet Heads
        let speedFrac = min(1.0, t.speedKmh / 118.0)
        let activePairs = Int(speedFrac * 24.0)
        for i in 0..<24 {
            let lit = i < activePairs
            let col: SKColor = lit ? (i > 18 ? .white : (i > 12 ? pal.secondarySK : pal.primarySK))
                                   : SKColor(white: 1.0, alpha: 0.10)
            arcSegments[i * 2].fillColor = col; arcSegments[i * 2 + 1].fillColor = col
        }
        let leadDeg = 232.0 - Double(speedFrac) * 104.0
        let lRad = CGFloat(leadDeg * .pi / 180.0), rRad = CGFloat((180.0 - leadDeg) * .pi / 180.0)
        cometLeft.position = CGPoint(x: cos(lRad) * 134, y: sin(lRad) * 134)
        cometRight.position = CGPoint(x: cos(rRad) * 134, y: sin(rRad) * 134)

        let activeBars = Int(speedFrac * Float(throttleBars.count))
        for (i, bar) in throttleBars.enumerated() {
            bar.fillColor = i < activeBars ? (i > 28 ? .white : (i > 18 ? pal.secondarySK : pal.primarySK))
                                           : SKColor(white: 1.0, alpha: 0.08)
        }
    }

    private func updateSynchroWaves(time: Float, warp: Float, pal: EVAGPUPalette) {
        let pA = CGMutablePath(), pB = CGMutablePath()
        let amp: CGFloat = 18.0 + CGFloat(warp) * 24.0
        let freq: CGFloat = 0.05 + CGFloat(warp) * 0.03
        let ph: CGFloat = CGFloat(time) * (8.0 + CGFloat(warp) * 14.0)
        for step in 0...32 {
            let nx = CGFloat(step) / 32.0
            let x = -364.0 + nx * 152.0
            let env = sin(nx * .pi)
            let yA = -64.0 + sin(nx * 152.0 * freq + ph) * amp * env
            let yB = -64.0 + sin(nx * 152.0 * freq * 1.15 - ph * 0.9 + 0.6) * amp * 0.85 * env
            if step == 0 { pA.move(to: CGPoint(x: x, y: yA)); pB.move(to: CGPoint(x: x, y: yB)) }
            else { pA.addLine(to: CGPoint(x: x, y: yA)); pB.addLine(to: CGPoint(x: x, y: yB)) }
        }
        synchroWaveA.path = pA; synchroWaveB.path = pB
        synchroWaveA.strokeColor = warp > 0.5 ? .white : pal.secondarySK
        synchroWaveB.strokeColor = pal.primarySK
    }

    private func updateVFX(t: EVAGPUTelemetry, time: Float, pal: EVAGPUPalette) {
        // 1. Rising L.C.L. Ambient Micro-Bubbles (fade out above warp 0.6)
        let bAlpha = max(0.0, 1.0 - CGFloat(t.warpIntensity) / 0.6) * 0.65
        for (i, item) in lclBubbles.enumerated() {
            item.node.alpha = bAlpha
            if bAlpha > 0.02 {
                let y = ((item.y0 + 240.0 + CGFloat(time) * item.spd).truncatingRemainder(dividingBy: 480.0)) - 240.0
                item.node.position = CGPoint(x: item.x + CGFloat(sin(Double(time) * 2.0 + Double(i)) * 8.0), y: y)
                item.node.fillColor = (i % 3 == 0) ? pal.secondarySK : pal.primarySK
            }
        }

        // 2. Radial Flying Plasma Sparks & 4-Corner High-Voltage Lightning Arcs
        if t.warpIntensity > 0.18 {
            let sp = CGMutablePath()
            for i in 0..<28 {
                let ang = CGFloat(i) * (2.0 * .pi / 28.0) + 0.13
                let z = CGFloat((Double(time) * (1.8 + Double(i % 4) * 0.4) + Double(i) * 0.17).truncatingRemainder(dividingBy: 1.0))
                let r0 = 130.0 + z * z * 280.0
                let r1 = r0 + 18.0 + z * 42.0
                sp.move(to: CGPoint(x: cos(ang) * r0, y: sin(ang) * r0))
                sp.addLine(to: CGPoint(x: cos(ang) * r1, y: sin(ang) * r1))
            }
            sparksNode.path = sp; sparksNode.strokeColor = pal.secondarySK

            let lp = CGMutablePath()
            let anchors: [(CGPoint, CGPoint)] = [
                (CGPoint(x: -120, y:  48), CGPoint(x: -196, y:  82)),
                (CGPoint(x: -120, y: -48), CGPoint(x: -196, y: -82)),
                (CGPoint(x:  120, y:  48), CGPoint(x:  196, y:  82)),
                (CGPoint(x:  120, y: -48), CGPoint(x:  196, y: -82)),
            ]
            for (idx, (p0, p1)) in anchors.enumerated() {
                lp.move(to: p0)
                for step in 1...5 {
                    let f = CGFloat(step) / 5.0
                    let jit = CGFloat(sin(time * 95 + Float(step * 3 + idx * 7))) * 15.0 * sin(f * .pi)
                    lp.addLine(to: CGPoint(x: p0.x + (p1.x - p0.x) * f, y: p0.y + (p1.y - p0.y) * f + jit))
                }
            }
            lightningNode.path = lp; lightningNode.strokeColor = pal.secondarySK
        } else {
            sparksNode.path = nil; lightningNode.path = nil
        }

        // 3. Bidirectional Energy Flow Orbs (Forward Accel vs Green `<< REGEN <<` Backflow)
        regenTagLabel.isHidden = !t.isRegen
        let fp = CGMutablePath()
        if t.isRegen || t.speedKmh > 28.0 {
            for k in 0..<3 {
                let y = CGFloat(-22 + k * 22)
                let prog = CGFloat((time * 2.4 + Float(k) * 0.28).truncatingRemainder(dividingBy: 1.0))
                let x = t.isRegen ? (-118.0 - prog * 76.0) : (-194.0 + prog * 76.0)
                fp.addEllipse(in: CGRect(x: x - 4, y: y - 4, width: 8, height: 8))
            }
            energyFlowNode.strokeColor = t.isRegen ? SKColor(red: 0.22, green: 1.0, blue: 0.08, alpha: 1) : pal.primarySK
            energyFlowNode.fillColor = .white
        }
        energyFlowNode.path = fp
    }
}
