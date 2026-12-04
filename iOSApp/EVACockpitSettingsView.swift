// Copyright (c) 2026 an
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).

#if os(iOS)
import SwiftUI

#if canImport(NinebotDashCore)
import NinebotDashCore
#endif

/// EVA 座舱的动效阈值设置：保存后立即生效，无需重启或重新编译。
struct EVACockpitSettingsView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var tuning = EVACockpitTuning.load()
    @State private var didSave = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("机甲觉醒（warp）")
                            Spacer()
                            Text("\(Int(tuning.warpThresholdKmh)) km/h")
                                .font(.system(.body, design: .monospaced))
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $tuning.warpThresholdKmh, in: 20...120, step: 5)
                        Text("到这里开始：配色转为绯红、标题切「警告」、隧道加速、整屏抖动、夹爪展开")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("动效起点")
                }

                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("全屏告警")
                            Spacer()
                            Text("\(Int(tuning.criticalThresholdKmh)) km/h")
                                .font(.system(.body, design: .monospaced))
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $tuning.criticalThresholdKmh,
                               in: (tuning.warpThresholdKmh + 5)...200, step: 5)
                        Text("到这里触发：滚动危险条、16 枚「警告」六边形、8 个报错窗、空间裂纹")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("告警触发")
                }

                Section {
                    Toggle("跨线冲击帧", isOn: $tuning.impactFlashEnabled)
                    Text("只在越过告警阈值的那 2 帧出现（白闪→红闪）。25–30fps 下约为 66–80ms 的整屏频闪，夜间骑行建议关闭。")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                Section("各效果实际触发速度") {
                    derivedRow("液压活塞伸出", tuning.pistonSpeedKmh)
                    derivedRow("火花 + 高压电弧", tuning.sparkSpeedKmh)
                    derivedRow("L.C.L. 气泡消失", tuning.bubbleFadeSpeedKmh)
                    derivedRow("夹爪完全展开", tuning.clampFullSpeedKmh)
                    derivedRow("全屏告警", tuning.criticalThresholdKmh)
                    Text("固定值：26 km/h 右侧切 A.T. 雷达；118 km/h 爬升弧与油门条满格。")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                Section {
                    Button {
                        tuning = tuning.normalized()
                        tuning.save()
                        didSave = true
                    } label: {
                        Label(didSave ? "已保存，已生效" : "保存并立即生效", systemImage: didSave ? "checkmark.circle.fill" : "checkmark.circle")
                    }

                    Button("恢复默认（45 / 100 / 冲击帧开）", role: .destructive) {
                        EVACockpitTuning.resetToDefaults()
                        tuning = EVACockpitTuning.load()
                        didSave = true
                    }
                }
            }
            .navigationTitle("EVA 座舱阈值")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    private func derivedRow(_ title: String, _ speed: Double) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text("\(Int(speed.rounded())) km/h")
                .font(.system(.body, design: .monospaced))
                .foregroundStyle(.secondary)
        }
    }
}

#endif
