#!/usr/bin/env python3
# Copyright (c) 2026 an
# SPDX-License-Identifier: GPL-3.0-only
# Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).
"""
One-shot rebrand for a NinebotDash fork (GPL-3.0 §7 compliance).

Changes, in one pass:
  1. Home-screen display name           iOSApp/Info.plist : CFBundleDisplayName
  2. Bundle identifier                  Tools/generate_xcodeproj.py (source of truth)
  3. Regenerates NinebotDash.xcodeproj  via Tools/generate_xcodeproj.py
  4. App icons (1024 AppIcon + 256 asset) resampled from your image via sips
  5. MODIFIED.md  (GPL-3.0 §5(a) "modified" notice with date)
  6. README banner stating this is an unofficial derivative

Deliberately NOT renamed: the Xcode target / product name / scheme (internal build
artifacts). §7(c) asks for a distinct *display* name, repository name and bundle id —
renaming the scheme would break CI paths and is not required.

Usage:
  python3 Tools/rebrand.py --name "EVA Dash" --bundle-id com.example.evadash --icon ~/icon.png
  python3 Tools/rebrand.py ... --dry-run
"""

import argparse
import datetime
import os
import re
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

INFO_PLIST = os.path.join(ROOT, "iOSApp", "Info.plist")
GEN_XCODEPROJ = os.path.join(ROOT, "Tools", "generate_xcodeproj.py")
APPICON = os.path.join(ROOT, "iOSApp", "Assets.xcassets", "AppIcon.appiconset", "AppIcon.png")
ASSET_ICON = os.path.join(ROOT, "assets", "app-icon.png")
README = os.path.join(ROOT, "README.md")
MODIFIED = os.path.join(ROOT, "MODIFIED.md")

BUNDLE_RE = re.compile(r"^[A-Za-z][A-Za-z0-9-]*(\.[A-Za-z0-9-]+)+$")

BANNER_START = "<!-- rebrand:start -->"
BANNER_END = "<!-- rebrand:end -->"


def fail(msg: str) -> None:
    print(f"error: {msg}", file=sys.stderr)
    sys.exit(1)


def patch_info_plist(name: str, dry: bool) -> str:
    text = open(INFO_PLIST, encoding="utf-8").read()
    new, n = re.subn(
        r"(<key>CFBundleDisplayName</key>\s*<string>)(.*?)(</string>)",
        lambda m: m.group(1) + name + m.group(3),
        text,
        count=1,
        flags=re.S,
    )
    if n == 0:
        fail("CFBundleDisplayName not found in Info.plist")
    if not dry:
        open(INFO_PLIST, "w", encoding="utf-8").write(new)
    return f"CFBundleDisplayName = {name}"


def patch_generator(bundle_id: str, dry: bool) -> str:
    text = open(GEN_XCODEPROJ, encoding="utf-8").read()
    matches = re.findall(r"PRODUCT_BUNDLE_IDENTIFIER = ([^;]+);", text)
    if not matches:
        fail("PRODUCT_BUNDLE_IDENTIFIER not found in Tools/generate_xcodeproj.py")
    new = re.sub(r"PRODUCT_BUNDLE_IDENTIFIER = [^;]+;",
                 f"PRODUCT_BUNDLE_IDENTIFIER = {bundle_id};", text)
    if not dry:
        open(GEN_XCODEPROJ, "w", encoding="utf-8").write(new)
    return f"PRODUCT_BUNDLE_IDENTIFIER = {bundle_id}  ({len(matches)} occurrences)"


def regen_project(dry: bool) -> str:
    if dry:
        return "would run Tools/generate_xcodeproj.py"
    out = subprocess.run([sys.executable, GEN_XCODEPROJ], cwd=ROOT,
                         capture_output=True, text=True)
    if out.returncode != 0:
        fail(f"generate_xcodeproj.py failed:\n{out.stdout}\n{out.stderr}")
    return "NinebotDash.xcodeproj regenerated"


def replace_icons(icon_path: str, dry: bool) -> str:
    if not os.path.isfile(icon_path):
        fail(f"icon not found: {icon_path}")
    if dry:
        return f"would resample {icon_path} -> 1024 AppIcon + 256 asset"
    for target, size in ((APPICON, 1024), (ASSET_ICON, 256)):
        out = subprocess.run(["sips", "-s", "format", "png", "-z", str(size), str(size),
                              icon_path, "--out", target],
                             capture_output=True, text=True)
        if out.returncode != 0:
            fail(f"sips failed for {target}:\n{out.stderr}")
    return f"icons replaced from {os.path.basename(icon_path)}"


def write_modified(name: str, bundle_id: str, dry: bool) -> str:
    today = datetime.date.today().isoformat()
    body = f"""# 已修改 / MODIFIED

本项目是 **NinebotDash** 的非官方衍生版本（unofficial derivative），依据 GPL-3.0 第 5(a) 与第 7(c) 条作出如下声明。

| 项 | 内容 |
|---|---|
| 显示名称 | {name} |
| Bundle ID | {bundle_id} |
| 修改日期 | {today} |
| 上游项目 | https://github.com/zyfzsi/NinebotDash （作者 Fancy / zyfzsi） |
| 许可证 | GPL-3.0-only + Section 7 附加条款，见 `LICENSE` 与 `NOTICE` |

## 相对上游的主要修改

- 新增 EVA 剧场版主题（GPU/Metal 渲染通道 + DashCanvas 矢量回退）
- 移除 Android 构建 job（仅保留 iOS）
- 新增 `EVACockpitTuning` 运行时阈值配置（warp / critical / impact flash）
- 品牌化：应用显示名称、Bundle ID、应用图标

本版本与 NinebotDash 官方无隶属、授权或背书关系。
"""
    if not dry:
        open(MODIFIED, "w", encoding="utf-8").write(body)
    return "MODIFIED.md written"


def patch_readme(name: str, bundle_id: str, dry: bool) -> str:
    text = open(README, encoding="utf-8").read()
    block = (f"{BANNER_START}\n"
             f"> **非官方修改版 / Unofficial derivative**  \n"
             f"> 本仓库为 **{name}**（{bundle_id}），基于 NinebotDash 修改，"
             f"与原作者无隶属关系。详见 [MODIFIED.md](MODIFIED.md)。\n"
             f"{BANNER_END}\n\n")
    if BANNER_START in text:
        text = re.sub(re.escape(BANNER_START) + r".*?" + re.escape(BANNER_END) + r"\n*",
                      block, text, count=1, flags=re.S)
    else:
        text = block + text
    if not dry:
        open(README, "w", encoding="utf-8").write(text)
    return "README banner updated"


def main() -> None:
    ap = argparse.ArgumentParser(description="Rebrand a NinebotDash fork (GPL-3.0 §7).")
    ap.add_argument("--name", required=True, help="home-screen display name, e.g. \"EVA Dash\"")
    ap.add_argument("--bundle-id", required=True, help="e.g. com.yourname.evadash")
    ap.add_argument("--icon", required=True, help="path to a square PNG (>=1024px recommended)")
    ap.add_argument("--dry-run", action="store_true")
    args = ap.parse_args()

    name = args.name.strip()
    bundle_id = args.bundle_id.strip()

    if not name or len(name) > 30:
        fail("display name must be 1..30 characters")
    if not BUNDLE_RE.match(bundle_id):
        fail(f"invalid bundle id: {bundle_id}")
    if bundle_id.startswith("com.zyfzsi.") or bundle_id.startswith("com.ninebotdash."):
        fail("bundle id collides with upstream / legacy identifiers — pick your own")

    steps = [
        patch_info_plist(name, args.dry_run),
        patch_generator(bundle_id, args.dry_run),
        regen_project(args.dry_run),
        replace_icons(args.icon, args.dry_run),
        write_modified(name, bundle_id, args.dry_run),
        patch_readme(name, bundle_id, args.dry_run),
    ]

    print(("DRY RUN — nothing written\n" if args.dry_run else "Rebrand complete\n"))
    for s in steps:
        print(f"  ✓ {s}")
    print("\nNext:")
    print("  1. git diff   (check Info.plist / generate_xcodeproj.py / README / MODIFIED.md)")
    print("  2. push to your fork -> GitHub Actions builds the unsigned IPA")
    print("  3. remember: keep LICENSE + NOTICE, and state the modification date in release notes")


if __name__ == "__main__":
    main()
