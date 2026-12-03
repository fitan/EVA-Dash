// Copyright (c) 2026 an
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).

import Foundation

// @ninebot-theme
// id: evacockpit
// swiftCase: evaCockpit
// kotlinCase: EVA_COCKPIT
// tier: community
// order: 1010
// name: EVA 剧场版
// shortTag: 初号机座舱
// subtitle: 八边形核心 · 约束夹爪 · 100km/h 全屏告警
// description: 福音战士剧场版风格：八边形陀螺核心配四枚梯形约束夹爪与爬升能量弧，左侧电源波形翼、右侧同步率读数，超过 100 km/h 触发滚动警戒条、十六枚警告六边形与八窗口报错洪流。
// author: @an
// appearance: dark
// brands: all
// screens: all
// tags: scifi, mechanical, racing
// entry: drawEVACockpitTheme
// reactive: true
// navigation: true
// mapBackdrop: true
// continuousDynamic: true

// MARK: - Palette

private func evaPrim(_ crit: Bool, _ warp: Double) -> DashColor {
    // Purple -> Crimson as warp rises, hard red at critical
    if crit {
        return rgba(255.0, 26.0, 74.0)
    }
    let purple = rgba(168.0, 85.0, 247.0)
    let crimson = rgba(255.0, 26.0, 74.0)
    return mixColor(purple, crimson, dClamp(warp * 0.75, 0.0, 1.0))
}

private func evaGreen() -> DashColor {
    return rgba(57.0, 255.0, 20.0)
}

private func evaPanelFill(_ a: Double) -> DashColor {
    return rgba(4.0, 2.0, 8.0, a)
}

// MARK: - Geometry helpers

private func evaHexPath(cx: Double, cy: Double, r: Double, rotDeg: Double) -> DashPath {
    let p = DashPath()
    for k in 0..<6 {
        let ang = (rotDeg + toDouble(k) * 60.0) * DASH_PI / 180.0
        let x = cx + dCos(ang) * r
        let y = cy + dSin(ang) * r
        if k == 0 {
            p.moveTo(x, y)
        } else {
            p.lineTo(x, y)
        }
    }
    p.close()
    return p
}

private func evaOctPath(cx: Double, cy: Double, r: Double, rotDeg: Double) -> DashPath {
    let p = DashPath()
    for k in 0..<8 {
        let ang = (rotDeg + toDouble(k) * 45.0) * DASH_PI / 180.0
        let x = cx + dCos(ang) * r
        let y = cy + dSin(ang) * r
        if k == 0 {
            p.moveTo(x, y)
        } else {
            p.lineTo(x, y)
        }
    }
    p.close()
    return p
}

private func evaPolyPath(_ pts: [DashPoint]) -> DashPath {
    let p = DashPath()
    var i = 0
    while i < pts.count {
        if i == 0 {
            p.moveTo(pts[i].x, pts[i].y)
        } else {
            p.lineTo(pts[i].x, pts[i].y)
        }
        i += 1
    }
    p.close()
    return p
}

// MARK: - Background art (tunnel + honeycomb + haze)

private func drawEVABackground(
    canvas: DashCanvas,
    cx: Double,
    cy: Double,
    warp: Double,
    phase: Double,
    starPhase: Double,
    prim: DashColor
) {
    // 1. Deep central haze (stand-in for bloom)
    canvas.drawRadialGlow(
        cx: cx, cy: cy, radius: 470.0,
        innerColor: withAlpha(prim, 0.20 + warp * 0.14),
        outerColor: rgba(0.0, 0.0, 0.0, 0.0)
    )
    canvas.drawRadialGlow(
        cx: cx, cy: cy, radius: 250.0,
        innerColor: rgba(255.0, 255.0, 255.0, 0.05 + warp * 0.03),
        outerColor: rgba(0.0, 0.0, 0.0, 0.0)
    )

    // 2. Dense honeycomb shell: 3 perspective rings, 108 hexes
    var ring = 0
    while ring < 3 {
        let rr = 130.0 + toDouble(ring) * 96.0
        let size = 30.0 - toDouble(ring) * 4.0
        let alpha = 0.26 - toDouble(ring) * 0.055
        var i = 0
        while i < 36 {
            let ang = (toDouble(ring) * 17.0 + toDouble(i) * 10.0) * DASH_PI / 180.0
            let hx = cx + dCos(ang) * rr
            let hy = cy + dSin(ang) * rr * 0.62
            let hp = evaHexPath(cx: hx, cy: hy, r: size, rotDeg: 30.0)
            canvas.strokePath(path: hp, color: withAlpha(prim, alpha + warp * 0.05), lineWidth: 1.0)
            i += 1
        }
        ring += 1
    }

    // 3. A.T. Field rings (slow counter-rotating octagons)
    var at = 0
    while at < 3 {
        let r = 176.0 + toDouble(at) * 36.0
        let spin = (at == 1) ? -42.0 : 26.0
        let op = evaOctPath(cx: cx, cy: cy, r: r, rotDeg: 22.5 + phase * spin)
        canvas.strokePath(path: op, color: withAlpha(prim, 0.13 - toDouble(at) * 0.032), lineWidth: 1.0)
        at += 1
    }

    // 4. Perspective floor grid scrolling toward the viewer
    let vpY = cy + 56.0
    var fi = 0
    while fi <= 16 {
        let t = toDouble(fi) / 16.0 - 0.5
        canvas.drawLine(
            x1: cx + t * 1320.0, y1: 486.0,
            x2: cx + t * 130.0, y2: vpY,
            color: withAlpha(prim, 0.13), width: 1.0
        )
        fi += 1
    }
    var hi = 0
    while hi < 8 {
        let tt = dRem(toDouble(hi) / 8.0 + phase, 1.0)
        let y = vpY + tt * tt * (486.0 - vpY)
        canvas.drawLine(x1: 0.0, y1: y, x2: 848.0, y2: y,
                        color: withAlpha(prim, 0.05 + tt * 0.13), width: 1.0 + tt * 0.8)
        hi += 1
    }

    // 5. Perspective hex gates rushing outward (the warp tunnel)
    var g = 0
    while g < 9 {
        let f = dRem(toDouble(g) / 9.0 + phase, 1.0)
        let r = 44.0 + f * f * 430.0
        let a = (1.0 - f) * (0.30 + warp * 0.65)
        let gp = evaOctPath(cx: cx, cy: cy, r: r, rotDeg: 22.5 + f * 26.0)
        canvas.strokePath(path: gp, color: withAlpha(prim, a), lineWidth: 1.0 + (1.0 - f) * 1.8)
        g += 1
    }

    // 6. Radial speed lines
    var k = 0
    while k < 48 {
        let ang = toDouble(k) * 7.5 * DASH_PI / 180.0 + 0.09
        let z = dRem(toDouble(k) / 48.0 + starPhase * 1.4, 1.0)
        let r0 = 140.0 + z * z * 270.0
        let r1 = r0 + 22.0 + z * 96.0
        canvas.drawLine(
            x1: cx + dCos(ang) * r0, y1: cy + dSin(ang) * r0 * 0.72,
            x2: cx + dCos(ang) * r1, y2: cy + dSin(ang) * r1 * 0.72,
            color: withAlpha(prim, 0.08 + warp * 0.30),
            width: 1.0 + warp * 1.5
        )
        k += 1
    }

    // 7. Vignette (four edge ramps)
    canvas.fillLinearGradient(rect: DashRect(x: 0.0, y: 0.0, width: 848.0, height: 96.0),
                              x1: 0.0, y1: 0.0, x2: 0.0, y2: 96.0,
                              colors: [rgba(0.0, 0.0, 0.0, 0.88), rgba(0.0, 0.0, 0.0, 0.0)])
    canvas.fillLinearGradient(rect: DashRect(x: 0.0, y: 384.0, width: 848.0, height: 96.0),
                              x1: 0.0, y1: 480.0, x2: 0.0, y2: 384.0,
                              colors: [rgba(0.0, 0.0, 0.0, 0.88), rgba(0.0, 0.0, 0.0, 0.0)])
    canvas.fillLinearGradient(rect: DashRect(x: 0.0, y: 0.0, width: 150.0, height: 480.0),
                              x1: 0.0, y1: 0.0, x2: 150.0, y2: 0.0,
                              colors: [rgba(0.0, 0.0, 0.0, 0.80), rgba(0.0, 0.0, 0.0, 0.0)])
    canvas.fillLinearGradient(rect: DashRect(x: 698.0, y: 0.0, width: 150.0, height: 480.0),
                              x1: 848.0, y1: 0.0, x2: 698.0, y2: 0.0,
                              colors: [rgba(0.0, 0.0, 0.0, 0.80), rgba(0.0, 0.0, 0.0, 0.0)])

    // 8. CRT scanlines
    var sy = 50.0
    while sy < 480.0 {
        canvas.drawLine(x1: 0.0, y1: sy, x2: 848.0, y2: sy, color: rgba(0.0, 0.0, 0.0, 0.13), width: 1.0)
        sy += 4.0
    }
}

// MARK: - Left wing (power / battery / waveform)

private func drawEVALeftWing(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    pal: DashThemePalette,
    prim: DashColor,
    warp: Double
) {
    let x0 = 10.0
    let y0 = 58.0
    let w = 226.0
    let h = 372.0

    let panel = evaPolyPath([
        DashPoint(x: x0, y: y0 + 14.0),
        DashPoint(x: x0 + w - 20.0, y: y0),
        DashPoint(x: x0 + w, y: y0 + 14.0),
        DashPoint(x: x0 + w, y: y0 + h - 14.0),
        DashPoint(x: x0 + w - 20.0, y: y0 + h),
        DashPoint(x: x0, y: y0 + h - 14.0),
    ])
    canvas.fillPath(path: panel, color: evaPanelFill(0.80))
    canvas.strokePath(path: panel, color: rgba(255.0, 255.0, 255.0, 0.20), lineWidth: 1.4)
    // Bevel: bright top edge + inner inset to fake 2.5D thickness
    canvas.drawLine(x1: x0 + 2.0, y1: y0 + 15.0, x2: x0 + w - 19.0, y2: y0 + 2.0,
                    color: withAlpha(prim, 0.60), width: 1.6)
    canvas.drawLine(x1: x0 + 3.0, y1: y0 + h - 16.0, x2: x0 + w - 21.0, y2: y0 + h - 2.0,
                    color: withAlpha(prim, 0.35), width: 1.2)
    canvas.strokePath(path: evaPolyPath([
        DashPoint(x: x0 + 5.0, y: y0 + 18.0),
        DashPoint(x: x0 + w - 22.0, y: y0 + 5.0),
        DashPoint(x: x0 + w - 5.0, y: y0 + 18.0),
        DashPoint(x: x0 + w - 5.0, y: y0 + h - 18.0),
        DashPoint(x: x0 + w - 22.0, y: y0 + h - 5.0),
        DashPoint(x: x0 + 5.0, y: y0 + h - 17.0),
    ]), color: rgba(255.0, 255.0, 255.0, 0.07), lineWidth: 1.0)

    canvas.drawText(text: "主電源：内部 INTERNAL", x: x0 + 14.0, y: y0 + 20.0, size: 9.0,
                   weight: DashFontWeight.bold, color: pal.textSecondary, align: DashTextAlign.left)

    var batPct = 0
    if let pct = ctx.battery.percent {
        batPct = pct
    }
    canvas.drawText(text: "\(batPct)%", x: x0 + 14.0, y: y0 + 58.0, size: 34.0,
                   weight: DashFontWeight.heavy, color: pal.textPrimary, align: DashTextAlign.left, monoDigits: true)

    canvas.drawText(text: "活動限界", x: x0 + 112.0, y: y0 + 44.0, size: 9.0,
                   weight: DashFontWeight.bold, color: pal.textMuted, align: DashTextAlign.left)

    var rangeText = ""
    if let rk = s_rangeKm(ctx.s) {
        rangeText = fmt1(rk) + "K"
        canvas.drawText(text: rangeText, x: x0 + 112.0, y: y0 + 60.0, size: 15.0,
                       weight: DashFontWeight.bold, color: prim, align: DashTextAlign.left, monoDigits: true)
    }

    // 10 segmented battery cells
    var c = 0
    let lit = iClamp(batPct / 10, 0, 10)
    while c < 10 {
        let rect = DashRect(x: x0 + 14.0 + toDouble(c) * 17.0, y: y0 + 82.0, width: 13.0, height: 20.0)
        let col = c < lit ? (c >= 7 ? evaGreen() : prim) : rgba(255.0, 255.0, 255.0, 0.10)
        canvas.fillRect(rect: rect, color: col)
        c += 1
    }

    canvas.drawText(text: "シンクロ波形 SYNCHRO", x: x0 + 14.0, y: y0 + 122.0, size: 9.0,
                   weight: DashFontWeight.bold, color: pal.textMuted, align: DashTextAlign.left)

    // Oscilloscope frame
    let scope = DashRect(x: x0 + 14.0, y: y0 + 136.0, width: 198.0, height: 96.0)
    canvas.fillRect(rect: scope, color: rgba(255.0, 255.0, 255.0, 0.03))
    canvas.strokePath(path: evaPolyPath([
        DashPoint(x: scope.x, y: scope.y),
        DashPoint(x: scope.x + scope.width, y: scope.y),
        DashPoint(x: scope.x + scope.width, y: scope.y + scope.height),
        DashPoint(x: scope.x, y: scope.y + scope.height),
    ]), color: rgba(255.0, 255.0, 255.0, 0.14), lineWidth: 1.0)

    var g = 1
    while g < 4 {
        let gy = scope.y + scope.height * toDouble(g) / 4.0
        canvas.drawLine(x1: scope.x, y1: gy, x2: scope.x + scope.width, y2: gy,
                        color: rgba(255.0, 255.0, 255.0, 0.06), width: 1.0)
        g += 1
    }

    // Dual-channel waveform straight from the speed history
    let wa = DashPath()
    let wb = DashPath()
    let amp = 16.0 + warp * 22.0
    var step = 0
    while step <= 32 {
        let nx = toDouble(step) / 32.0
        let px = scope.x + 6.0 + nx * (scope.width - 12.0)
        let env = dSin(nx * DASH_PI)
        let phase = ctx.now * (2.5 + warp * 4.0)
        let ya = scope.midY + dSin(nx * 9.0 + phase) * amp * env
        let yb = scope.midY + dSin(nx * 10.4 - phase * 0.9 + 0.6) * amp * env * 0.8
        if step == 0 {
            wa.moveTo(px, ya)
            wb.moveTo(px, yb)
        } else {
            wa.lineTo(px, ya)
            wb.lineTo(px, yb)
        }
        step += 1
    }
    canvas.strokePath(path: wa, color: warp > 0.5 ? rgba(255.0, 255.0, 255.0, 0.95) : evaGreen(), lineWidth: 1.8)
    canvas.strokePath(path: wb, color: prim, lineWidth: 1.6)

    // Power readout (always whole watts integer, never kW)
    var powerText = "-- W"
    if let watts = ctx.s.vehiclePowerWatts {
        powerText = fmt0(watts) + " W"
    } else if let watts = ctx.power.watts {
        powerText = fmt0(watts) + " W"
    }
    canvas.drawText(text: powerText, x: x0 + 16.0, y: y0 + 262.0, size: 27.0,
                   weight: DashFontWeight.heavy, color: pal.textPrimary, align: DashTextAlign.left, monoDigits: true)

    // Legible status block
    canvas.drawText(text: "出力", x: x0 + 16.0, y: y0 + 292.0, size: 10.0,
                   weight: DashFontWeight.bold, color: pal.textMuted, align: DashTextAlign.left)
    canvas.drawText(text: "SYNC " + fmt0(ctx.fx.speedFrac * 100.0) + "%", x: x0 + 16.0, y: y0 + 314.0, size: 12.0,
                   weight: DashFontWeight.bold, color: prim, align: DashTextAlign.left, monoDigits: true)

    var voltText = ""
    if let v = ctx.battery.voltageVolts {
        voltText = fmt1(v) + "V"
        canvas.drawText(text: voltText, x: x0 + 16.0, y: y0 + 338.0, size: 13.0,
                       weight: DashFontWeight.bold, color: pal.textSecondary, align: DashTextAlign.left, monoDigits: true)
    }
}

private func s_rangeKm(_ s: TelemetrySnapshot) -> Double? {
    return s.vehicleRangeKm
}

// MARK: - Core (octagon + compass + arcs + clamps + speed)

private func drawEVACore(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    pal: DashThemePalette,
    prim: DashColor,
    warp: Double,
    crit: Bool
) {
    let cx = 424.0
    let cy = 256.0
    let deploy = dClamp(warp * 1.45, 0.0, 1.0)

    // 60-tick compass ring
    var k = 0
    while k < 60 {
        let ang = toDouble(k) * 6.0 * DASH_PI / 180.0 - DASH_PI / 2.0
        let major = (k % 5 == 0)
        let r0 = major ? 150.0 : 156.0
        let c = rgba(255.0, 255.0, 255.0, major ? 0.70 : 0.22)
        canvas.drawLine(
            x1: cx + dCos(ang) * r0, y1: cy + dSin(ang) * r0,
            x2: cx + dCos(ang) * 164.0, y2: cy + dSin(ang) * 164.0,
            color: c, width: major ? 2.0 : 1.0
        )
        k += 1
    }

    // Inner gear ring (only when clamps deploy)
    if deploy > 0.03 {
        canvas.drawArc(cx: cx, cy: cy, radius: 124.0, startDeg: 0.0, endDeg: 360.0,
                       color: withAlpha(evaGreen(), 0.55 * deploy), lineWidth: 2.5, cap: DashLineCap.butt)
        var tick = 0
        while tick < 36 {
            let ang = toDouble(tick) * 10.0 * DASH_PI / 180.0 + ctx.now
            canvas.drawLine(
                x1: cx + dCos(ang) * 120.0, y1: cy + dSin(ang) * 120.0,
                x2: cx + dCos(ang) * 128.0, y2: cy + dSin(ang) * 128.0,
                color: withAlpha(evaGreen(), 0.35 * deploy), width: 1.5
            )
            tick += 1
        }
    }

    // Twin climbing arcs (24 segments per side, 126..142)
    let speedFrac = dClamp(ctx.s.speedKmh / 118.0, 0.0, 1.0)
    let active = iClamp(roundInt(speedFrac * 24.0), 0, 24)
    var seg = 0
    while seg < 24 {
        let lit = seg < active
        let col: DashColor
        if lit {
            col = seg > 18 ? rgba(255.0, 255.0, 255.0, 0.95) : (seg > 12 ? evaGreen() : prim)
        } else {
            col = rgba(255.0, 255.0, 255.0, 0.10)
        }
        let a0 = 232.0 - toDouble(seg) * 104.0 / 24.0
        let a1 = a0 - 2.6
        canvas.drawArc(cx: cx, cy: cy, radius: 141.0, startDeg: a1, endDeg: a0, color: col, lineWidth: 7.0, cap: DashLineCap.butt)
        canvas.drawArc(cx: cx, cy: cy, radius: 141.0, startDeg: 540.0 - a0, endDeg: 540.0 - a1, color: col, lineWidth: 7.0, cap: DashLineCap.butt)
        seg += 1
    }

    // Comet heads at arc leading tips
    let lead = 232.0 - speedFrac * 104.0
    let la = lead * DASH_PI / 180.0
    let ra = (180.0 - lead) * DASH_PI / 180.0
    canvas.fillCircle(cx: cx + dCos(la) * 132.0, cy: cy + dSin(la) * 132.0, radius: 4.5, color: rgba(255.0, 255.0, 255.0, 0.95))
    canvas.fillCircle(cx: cx + dCos(ra) * 132.0, cy: cy + dSin(ra) * 132.0, radius: 4.5, color: rgba(255.0, 255.0, 255.0, 0.95))

    // Octagon head plate (double outline like the original)
    let plate = evaOctPath(cx: cx, cy: cy, r: 112.0, rotDeg: 22.5)
    canvas.fillPath(path: plate, color: rgba(3.0, 2.0, 6.0, 0.94))
    // Layered strokes approximate the missing bloom pass
    canvas.strokePath(path: plate, color: withAlpha(prim, 0.05), lineWidth: 16.0)
    canvas.strokePath(path: plate, color: withAlpha(prim, 0.12), lineWidth: 9.0)
    canvas.strokePath(path: plate, color: withAlpha(prim, 0.32), lineWidth: 4.5)
    canvas.strokePath(path: plate, color: prim, lineWidth: 2.6)
    let inner = evaOctPath(cx: cx, cy: cy, r: 104.0, rotDeg: 22.5)
    canvas.strokePath(path: inner, color: withAlpha(prim, 0.45), lineWidth: 1.2)

    // Four trapezoid restraint clamps + energy bars
    let dist = 118.0 + deploy * 26.0
    var ci = 0
    while ci < 4 {
        let deg = toDouble(ci) * 90.0 + 45.0
        let ang = deg * DASH_PI / 180.0
        let px = cx + dCos(ang) * dist
        let py = cy + dSin(ang) * dist
        let tx = -dSin(ang)
        let ty = dCos(ang)
        let nx = dCos(ang)
        let ny = dSin(ang)
        let halfOut = 23.0
        let halfIn = 16.0
        let thick = 8.0
        let jaw = evaPolyPath([
            DashPoint(x: px - tx * halfOut - nx * thick, y: py - ty * halfOut - ny * thick),
            DashPoint(x: px + tx * halfOut - nx * thick, y: py + ty * halfOut - ny * thick),
            DashPoint(x: px + tx * halfIn + nx * thick, y: py + ty * halfIn + ny * thick),
            DashPoint(x: px - tx * halfIn + nx * thick, y: py - ty * halfIn + ny * thick),
        ])
        canvas.fillPath(path: jaw, color: rgba(28.0, 18.0, 40.0, 0.96))
        canvas.strokePath(path: jaw, color: rgba(240.0, 240.0, 245.0, 0.92), lineWidth: 1.6)

        // Groove + always-lit energy bar
        let barLen = 30.0 * (0.55 + 0.45 * deploy)
        let glow = crit ? (0.60 + 0.40 * dSin(ctx.now * 24.0)) : (0.80 + 0.20 * dSin(ctx.now * 2.4))
        let barCol = crit ? prim : evaGreen()
        canvas.drawLine(
            x1: px - tx * barLen * 0.5, y1: py - ty * barLen * 0.5,
            x2: px + tx * barLen * 0.5, y2: py + ty * barLen * 0.5,
            color: rgba(2.0, 2.0, 4.0, 0.9), width: 8.0
        )
        canvas.drawLine(
            x1: px - tx * barLen * 0.5, y1: py - ty * barLen * 0.5,
            x2: px + tx * barLen * 0.5, y2: py + ty * barLen * 0.5,
            color: withAlpha(barCol, dClamp(glow, 0.0, 1.0)), width: 4.0
        )

        // Hydraulic piston stub toward the plate
        canvas.drawLine(
            x1: cx + dCos(ang) * 108.0, y1: cy + dSin(ang) * 108.0,
            x2: px, y2: py,
            color: withAlpha(crit ? prim : evaGreen(), 0.35 + 0.5 * deploy),
            width: 2.0 + deploy * 1.4
        )
        ci += 1
    }

    // Speed readout
    let spd = dMax(0.0, ctx.s.speedKmh)
    let spdInt = iMax(0, roundInt(spd))
    var spdText = fmt0(toDouble(spdInt))
    if spdInt < 10 {
        spdText = "0" + spdText
    }
    let size = spdInt >= 100 ? 92.0 : 108.0
    let shakeX = dSin(ctx.now * 26.0) * warp * 2.2
    // Halo pass first (fake bloom), then ghost, then the solid digit face
    canvas.drawText(text: spdText, x: cx + shakeX, y: cy, size: size * 1.08,
                   weight: DashFontWeight.heavy, color: withAlpha(prim, 0.16), align: DashTextAlign.center,
                   monoDigits: true, skew: 0.12)
    canvas.drawText(text: spdText, x: cx + 4.0 + shakeX, y: cy + 2.0, size: size,
                   weight: DashFontWeight.heavy, color: withAlpha(prim, 0.75), align: DashTextAlign.center,
                   monoDigits: true, skew: 0.12)
    canvas.drawText(text: spdText, x: cx + shakeX, y: cy, size: size,
                   weight: DashFontWeight.heavy, color: rgba(255.0, 255.0, 255.0), align: DashTextAlign.center,
                   monoDigits: true, glowColor: withAlpha(prim, 0.65), skew: 0.12)
    canvas.drawText(text: "KM/H", x: cx, y: cy + 62.0, size: 13.0,
                   weight: DashFontWeight.bold, color: pal.textSecondary, align: DashTextAlign.center)

    // Mode badge
    let badge = DashRect(x: cx - 96.0, y: cy + 84.0, width: 192.0, height: 28.0)
    canvas.fillRect(rect: badge, color: crit ? prim : evaPanelFill(0.85))
    canvas.strokePath(path: evaPolyPath([
        DashPoint(x: badge.x, y: badge.y),
        DashPoint(x: badge.x + badge.width, y: badge.y),
        DashPoint(x: badge.x + badge.width, y: badge.y + badge.height),
        DashPoint(x: badge.x, y: badge.y + badge.height),
    ]), color: prim, lineWidth: 1.5)
    var badgeText = "同期 // SYNC"
    if crit {
        badgeText = "限界突破 OVERLIMIT"
    } else if warp > 0.08 {
        badgeText = "覚醒 // BERSERK"
    }
    canvas.drawText(text: badgeText, x: cx, y: cy + 98.0, size: 13.0,
                   weight: DashFontWeight.heavy, color: crit ? rgba(0.0, 0.0, 0.0) : rgba(255.0, 255.0, 255.0),
                   align: DashTextAlign.center)
}

// MARK: - Right dock (sync rate / g / berserk)

private func drawEVARightDock(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    pal: DashThemePalette,
    prim: DashColor,
    warp: Double,
    crit: Bool
) {
    let x0 = 614.0
    let y0 = 282.0
    let w = 226.0
    let h = 150.0

    let panel = evaPolyPath([
        DashPoint(x: x0, y: y0 + 10.0),
        DashPoint(x: x0 + w - 18.0, y: y0),
        DashPoint(x: x0 + w, y: y0 + 10.0),
        DashPoint(x: x0 + w, y: y0 + h),
        DashPoint(x: x0, y: y0 + h),
    ])
    canvas.fillPath(path: panel, color: evaPanelFill(0.80))
    canvas.strokePath(path: panel, color: rgba(255.0, 255.0, 255.0, 0.20), lineWidth: 1.2)

    canvas.drawText(text: "A.T. 領域 TARGET LOCK", x: x0 + 12.0, y: y0 + 16.0, size: 9.0,
                   weight: DashFontWeight.bold, color: pal.textSecondary, align: DashTextAlign.left)

    // Concentric octagonal lock rings + moving G dot
    let rcx = x0 + 40.0
    let rcy = y0 + 62.0
    var ri = 0
    while ri < 3 {
        let rr = ri == 0 ? 32.0 : (ri == 1 ? 21.0 : 10.0)
        let ring = evaOctPath(cx: rcx, cy: rcy, r: rr, rotDeg: 22.5)
        canvas.strokePath(path: ring, color: rgba(255.0, 255.0, 255.0, 0.30), lineWidth: 1.1)
        ri += 1
    }
    let gy = dClamp(ctx.s.longitudinalG * -11.0, -22.0, 22.0)
    canvas.fillCircle(cx: rcx + dSin(ctx.now * 3.2) * warp * 4.0, cy: rcy + gy, radius: 4.0,
                      color: rgba(255.0, 255.0, 255.0, 0.95))

    canvas.drawText(text: fmt1(dAbs(ctx.s.longitudinalG)) + "G", x: x0 + 82.0, y: y0 + 58.0, size: 26.0,
                   weight: DashFontWeight.heavy, color: pal.textPrimary, align: DashTextAlign.left, monoDigits: true)

    canvas.drawText(text: "シンクロ率 SYNC RATE", x: x0 + 82.0, y: y0 + 84.0, size: 9.0,
                   weight: DashFontWeight.bold, color: pal.textMuted, align: DashTextAlign.left)

    var sync = 62.0 + ctx.fx.speedFrac * 420.0
    if crit {
        sync = 400.0 + ctx.fx.speedFrac * 88.8
    }
    canvas.drawText(text: fmt1(sync) + "%", x: x0 + 82.0, y: y0 + 104.0, size: 22.0,
                   weight: DashFontWeight.heavy, color: warp > 0.4 ? evaGreen() : pal.textPrimary,
                   align: DashTextAlign.left, monoDigits: true)

    // BERSERK button
    var btnText = "覚醒待機 ARMED"
    if crit {
        btnText = "制御不能 ERROR"
    } else if warp > 0.08 {
        btnText = "暴走 BERSERK"
    }
    let btn = DashRect(x: x0 + 12.0, y: y0 + 116.0, width: 202.0, height: 26.0)
    canvas.fillRect(rect: btn, color: warp > 0.08 ? prim : evaPanelFill(0.6))
    canvas.strokePath(path: evaPolyPath([
        DashPoint(x: btn.x, y: btn.y),
        DashPoint(x: btn.x + btn.width, y: btn.y),
        DashPoint(x: btn.x + btn.width, y: btn.y + btn.height),
        DashPoint(x: btn.x, y: btn.y + btn.height),
    ]), color: prim, lineWidth: 1.4)
    canvas.drawText(text: btnText, x: btn.x + btn.width * 0.5, y: btn.y + 13.0, size: 14.0,
                   weight: DashFontWeight.heavy, color: warp > 0.08 ? rgba(0.0, 0.0, 0.0) : rgba(255.0, 255.0, 255.0),
                   align: DashTextAlign.center)
}

// MARK: - Top chrome / bottom strip

private func drawEVAChrome(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    pal: DashThemePalette,
    prim: DashColor,
    warp: Double,
    crit: Bool
) {
    // MAGI badges
    var b = 0
    while b < 3 {
        let rect = DashRect(x: 12.0 + toDouble(b) * 46.0, y: 56.0, width: 40.0, height: 18.0)
        canvas.fillRect(rect: rect, color: withAlpha(prim, 0.16))
        canvas.strokePath(path: evaPolyPath([
            DashPoint(x: rect.x, y: rect.y),
            DashPoint(x: rect.x + rect.width, y: rect.y),
            DashPoint(x: rect.x + rect.width, y: rect.y + rect.height),
            DashPoint(x: rect.x, y: rect.y + rect.height),
        ]), color: prim, lineWidth: 1.2)
        var label = "M-1"
        if b == 1 {
            label = "B-2"
        } else if b == 2 {
            label = "C-3"
        }
        canvas.drawText(text: label, x: rect.midX, y: rect.midY, size: 9.0,
                       weight: DashFontWeight.bold, color: pal.textPrimary, align: DashTextAlign.center)
        b += 1
    }

    // Header
    var header = "警告 // 初号機 覚醒 BERSERK"
    if crit {
        header = "緊急警告 // 限界突破 OVERLIMIT"
    } else if warp < 0.08 {
        header = "EVA-01 // 神経接続 SYNC"
    }
    if !crit {
        canvas.drawText(text: header, x: 424.0, y: 66.0, size: 13.0,
                       weight: DashFontWeight.bold, color: warp > 0.1 ? prim : pal.textPrimary,
                       align: DashTextAlign.center)
    }

    // Bottom throttle strip
    let bars = 30
    let litBars = iClamp(roundInt(ctx.fx.speedFrac * toDouble(bars)), 0, bars)
    var i = 0
    while i < bars {
        let rect = DashRect(x: 12.0 + toDouble(i) * 14.0, y: 444.0, width: 11.0, height: 16.0)
        let col: DashColor
        if i < litBars {
            col = i > 24 ? rgba(255.0, 255.0, 255.0, 0.95) : (i > 17 ? evaGreen() : prim)
        } else {
            col = rgba(255.0, 255.0, 255.0, 0.08)
        }
        canvas.fillRect(rect: rect, color: col)
        i += 1
    }

    // Required clock + trip
    canvas.drawText(text: snapshotClockText(ctx.s), x: 470.0, y: 452.0, size: 15.0,
                   weight: DashFontWeight.bold, color: pal.textPrimary, align: DashTextAlign.left, monoDigits: true)
    canvas.drawText(text: fmt1(ctx.s.tripDistanceKm) + " km", x: 566.0, y: 452.0, size: 13.0,
                   weight: DashFontWeight.bold, color: pal.textSecondary, align: DashTextAlign.left, monoDigits: true)

    // Compact frameless TPMS (Spec v3.2): only when real samples exist, never a "-- bar" placeholder.
    if ctx.effectiveTires.hasSamples,
       let front = ctx.effectiveTires.frontPressureBar,
       let rear = ctx.effectiveTires.rearPressureBar {
        canvas.drawText(text: "F", x: 690.0, y: 452.0, size: 9.0,
                       weight: DashFontWeight.bold, color: pal.textMuted, align: DashTextAlign.left)
        canvas.drawText(text: fmt1(front), x: 704.0, y: 452.0, size: 13.0,
                       weight: DashFontWeight.bold, color: pal.textPrimary, align: DashTextAlign.left, monoDigits: true)
        canvas.drawText(text: "R", x: 760.0, y: 452.0, size: 9.0,
                       weight: DashFontWeight.bold, color: pal.textMuted, align: DashTextAlign.left)
        canvas.drawText(text: fmt1(rear), x: 774.0, y: 452.0, size: 13.0,
                       weight: DashFontWeight.bold, color: pal.textPrimary, align: DashTextAlign.left, monoDigits: true)
    }
}

// MARK: - Critical alert suite

private func drawEVAAlertSuite(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    prim: DashColor
) {
    let red = rgba(255.0, 15.0, 36.0, 0.94)
    let dark = rgba(12.0, 2.0, 5.0, 0.92)
    let tick = toInt(dRem(ctx.now, 1.0) * 10.0)

    // Scrim: dim the side panels so the alert windows read as solid overlays
    // instead of leaving broken text fragments peeking through.
    canvas.fillRect(rect: DashRect(x: 8.0, y: 56.0, width: 230.0, height: 378.0), color: rgba(26.0, 0.0, 7.0, 0.66))
    canvas.fillRect(rect: DashRect(x: 612.0, y: 280.0, width: 230.0, height: 154.0), color: rgba(26.0, 0.0, 7.0, 0.66))

    // Top & bottom scrolling hazard bands
    canvas.fillRect(rect: DashRect(x: 0.0, y: 50.0, width: 848.0, height: 22.0), color: red)
    canvas.fillRect(rect: DashRect(x: 0.0, y: 444.0, width: 848.0, height: 22.0), color: red)
    let scroll = dRem(ctx.now * 26.0, 32.0)
    var ch = 0
    while ch < 28 {
        let x = toDouble(ch) * 32.0 - scroll
        let top = evaPolyPath([
            DashPoint(x: x, y: 50.0),
            DashPoint(x: x + 14.0, y: 50.0),
            DashPoint(x: x + 28.0, y: 72.0),
            DashPoint(x: x + 14.0, y: 72.0),
        ])
        canvas.fillPath(path: top, color: rgba(0.0, 0.0, 0.0, 0.85))
        let bot = evaPolyPath([
            DashPoint(x: x, y: 444.0),
            DashPoint(x: x + 14.0, y: 444.0),
            DashPoint(x: x + 28.0, y: 466.0),
            DashPoint(x: x + 14.0, y: 466.0),
        ])
        canvas.fillPath(path: bot, color: rgba(0.0, 0.0, 0.0, 0.85))
        ch += 1
    }
    canvas.fillRect(rect: DashRect(x: 164.0, y: 52.0, width: 520.0, height: 18.0), color: rgba(0.0, 0.0, 0.0, 0.92))
    canvas.drawText(text: "緊急警告 EMERGENCY // 速度限界超過 > 100 KM/H // 制御不能",
                   x: 424.0, y: 61.0, size: 10.0, weight: DashFontWeight.bold,
                   color: rgba(255.0, 30.0, 60.0), align: DashTextAlign.center)
    canvas.fillRect(rect: DashRect(x: 164.0, y: 446.0, width: 520.0, height: 18.0), color: rgba(0.0, 0.0, 0.0, 0.92))
    canvas.drawText(text: "シンクロ率 400% 突破 // 強制排出 不能 // EJECTION OFFLINE",
                   x: 424.0, y: 455.0, size: 10.0, weight: DashFontWeight.bold,
                   color: rgba(255.0, 30.0, 60.0), align: DashTextAlign.center)

    // 16 hexagonal 警告 tiles
    var hx = 0
    while hx < 16 {
        var px = 0.0
        var py = 0.0
        let col = hx % 8
        let row = hx / 8
        let dxs = [56.0, 128.0, 70.0, 142.0, 60.0, 132.0, 76.0, 148.0]
        let dys = [104.0, 140.0, 196.0, 232.0, 290.0, 326.0, 380.0, 410.0]
        // Right column keeps clear of the native 228x220 overlay (616..844 x 48..268).
        let rxs = [700.0, 784.0, 700.0, 784.0, 700.0, 784.0, 700.0, 784.0]
        let rys = [288.0, 288.0, 328.0, 328.0, 368.0, 368.0, 408.0, 408.0]
        if row == 0 {
            px = dxs[col]
            py = dys[col]
        } else {
            px = rxs[col]
            py = rys[col]
        }
        let inv = ((hx + tick) % 2 == 0)
        let outer = evaHexPath(cx: px, cy: py, r: 30.0, rotDeg: 30.0)
        let inner = evaHexPath(cx: px, cy: py, r: 26.0, rotDeg: 30.0)
        canvas.fillPath(path: outer, color: inv ? red : dark)
        canvas.strokePath(path: outer, color: inv ? rgba(255.0, 255.0, 255.0, 0.95) : red, lineWidth: 1.8)
        canvas.strokePath(path: inner, color: inv ? rgba(0.0, 0.0, 0.0, 0.9) : red, lineWidth: 1.0)
        canvas.drawText(text: "警告", x: px, y: py - 4.0, size: 16.0,
                       weight: DashFontWeight.heavy, color: inv ? rgba(0.0, 0.0, 0.0) : red,
                       align: DashTextAlign.center)
        canvas.drawText(text: "WARNING", x: px, y: py + 13.0, size: 7.0,
                       weight: DashFontWeight.bold, color: inv ? rgba(0.0, 0.0, 0.0) : red,
                       align: DashTextAlign.center)
        hx += 1
    }

    // 8 NERV error popups
    var p = 0
    while p < 8 {
        let pxs = [200.0, 210.0, 200.0, 210.0, 648.0, 638.0, 648.0, 638.0]
        let pys = [116.0, 200.0, 300.0, 384.0, 292.0, 334.0, 376.0, 418.0]
        let codes = ["ERR_0x100 // OVERLIMIT", "MAGI // CASPER-3", "SYNCHRO // OVERFLOW", "NERV // ACCESS DENIED",
                     "A.T.FIELD // COLLAPSE", "L.C.L. // THERMAL MAX", "MAGI // MELCHIOR-1", "ENTRY PLUG // LOCKED"]
        let msgs = ["速度限界超過 !!", "制御不能 ERROR", "神経接続 400%超", "緊急停止 拒絶 !!",
                    "絶対領域 臨界突破", "出力暴走 BERSERK", "システム 異常停止", "強制排出 不能 !!"]
        let inv = ((p + toInt(dRem(ctx.now, 1.0) * 8.0)) % 3 == 0)
        let bx = pxs[p] + dSin(ctx.now * 7.0 + toDouble(p) * 2.1) * 3.0
        let by = pys[p] + dCos(ctx.now * 8.2 + toDouble(p) * 1.7) * 2.5
        let box = DashRect(x: bx - 92.0, y: by - 23.0, width: 184.0, height: 46.0)
        canvas.fillRect(rect: box, color: inv ? red : dark)
        canvas.strokePath(path: evaPolyPath([
            DashPoint(x: box.x, y: box.y),
            DashPoint(x: box.x + box.width, y: box.y),
            DashPoint(x: box.x + box.width, y: box.y + box.height),
            DashPoint(x: box.x, y: box.y + box.height),
        ]), color: inv ? rgba(255.0, 255.0, 255.0, 0.95) : red, lineWidth: 1.6)
        canvas.fillRect(rect: DashRect(x: box.x, y: box.y, width: box.width, height: 14.0),
                        color: inv ? rgba(0.0, 0.0, 0.0, 0.9) : red)
        canvas.drawText(text: "■ " + codes[p], x: box.x + 6.0, y: box.y + 7.0, size: 7.5,
                       weight: DashFontWeight.bold, color: inv ? red : rgba(0.0, 0.0, 0.0),
                       align: DashTextAlign.left)
        canvas.drawText(text: msgs[p], x: box.midX, y: box.y + 26.0, size: 14.0,
                       weight: DashFontWeight.heavy, color: inv ? rgba(0.0, 0.0, 0.0) : red,
                       align: DashTextAlign.center)
        canvas.drawText(text: "[X]", x: box.maxX - 12.0, y: box.y + 7.0, size: 7.5,
                       weight: DashFontWeight.bold, color: inv ? red : rgba(0.0, 0.0, 0.0),
                       align: DashTextAlign.center)
        p += 1
    }

    // Spatial shatter cracks at the frame edges
    var cr = 0
    while cr < 4 {
        let pts: [DashPoint]
        if cr == 0 {
            pts = [DashPoint(x: 0.0, y: 176.0), DashPoint(x: 60.0, y: 152.0), DashPoint(x: 118.0, y: 166.0), DashPoint(x: 172.0, y: 128.0)]
        } else if cr == 1 {
            pts = [DashPoint(x: 0.0, y: 344.0), DashPoint(x: 70.0, y: 318.0), DashPoint(x: 126.0, y: 338.0), DashPoint(x: 180.0, y: 298.0)]
        } else if cr == 2 {
            pts = [DashPoint(x: 848.0, y: 340.0), DashPoint(x: 786.0, y: 316.0), DashPoint(x: 730.0, y: 336.0), DashPoint(x: 676.0, y: 300.0)]
        } else {
            pts = [DashPoint(x: 424.0, y: 480.0), DashPoint(x: 410.0, y: 430.0), DashPoint(x: 392.0, y: 396.0)]
        }
        let cp = DashPath()
        var pi = 0
        while pi < pts.count {
            if pi == 0 {
                cp.moveTo(pts[pi].x, pts[pi].y)
            } else {
                cp.lineTo(pts[pi].x, pts[pi].y)
            }
            pi += 1
        }
        canvas.strokePath(path: cp, color: rgba(255.0, 30.0, 72.0, 0.85), lineWidth: 2.0)
        cr += 1
    }
}

// MARK: - Entry

public func drawEVACockpitTheme(
    canvas: DashCanvas,
    powerFX: PowerFXState,
    reactiveFX: ReactiveThemeState,
    s: TelemetrySnapshot
) {
    let ctx = beginReactiveThemeFrame(
        themeKey: "evacockpit",
        canvas: canvas,
        state: reactiveFX,
        powerFX: powerFX,
        s: s
    )
    let sp = ctx.screen
    let fx = ctx.fx
    let speed = dMax(0.0, s.speedKmh)
    let warp = dClamp((speed - 45.0) / 55.0, 0.0, 1.0)
    let crit = speed >= 100.0

    let prim = evaPrim(crit, warp)
    let pal = DashThemePalette(
        isDark: true,
        bgPrimary: rgba(0.0, 0.0, 0.0),
        surfaceFill: rgba(10.0, 6.0, 18.0, 0.86),
        surfaceStroke: withAlpha(prim, 0.45),
        trackFill: rgba(255.0, 255.0, 255.0, 0.08),
        textPrimary: rgba(246.0, 250.0, 255.0),
        textSecondary: rgba(200.0, 194.0, 226.0),
        textMuted: rgba(160.0, 152.0, 196.0),
        accentPrimary: prim,
        accentSecondary: evaGreen(),
        accentWarn: rgba(255.0, 186.0, 48.0),
        accentDanger: rgba(255.0, 26.0, 72.0),
        accentRegen: evaGreen()
    )

    // 1. Pure black base so every native keepout stays R+G+B == 0
    canvas.fillRect(rect: DashRect(x: 0.0, y: 0.0, width: sp.width, height: sp.height), color: pal.bgPrimary)

    canvas.save()
    canvas.clipOutKeepouts()

    // 2. Design space: 848x480 letterboxed into any screen
    let DW = 848.0
    let DH = 480.0
    let k = dMin(sp.width / DW, sp.height / DH)
    canvas.save()
    canvas.translate(dx: (sp.width - DW * k) * 0.5, dy: (sp.height - DH * k) * 0.5)
    canvas.scale(sx: k, sy: k)

    drawEVABackground(canvas: canvas, cx: 424.0, cy: 256.0, warp: warp,
                      phase: fx.warpPhase, starPhase: fx.starPhase, prim: prim)
    drawEVALeftWing(canvas: canvas, ctx: ctx, pal: pal, prim: prim, warp: warp)
    drawEVARightDock(canvas: canvas, ctx: ctx, pal: pal, prim: prim, warp: warp, crit: crit)
    drawEVACore(canvas: canvas, ctx: ctx, pal: pal, prim: prim, warp: warp, crit: crit)
    drawEVAChrome(canvas: canvas, ctx: ctx, pal: pal, prim: prim, warp: warp, crit: crit)

    if crit {
        drawEVAAlertSuite(canvas: canvas, ctx: ctx, prim: prim)
    }

    canvas.restore()
    canvas.restore()
}
