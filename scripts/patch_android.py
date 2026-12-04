#!/usr/bin/env python3
"""把 Flutter 生成的 Android 脚手架对齐「漫库」的构建要求。

幂等：无论 android/ 是 CI 刚用 flutter create 生成的，还是仓库里已提交的，
每次构建前跑一遍即可。

修正项：
  * applicationId / namespace = com.bilibilicsg.manku
  * AndroidManifest 的 android:label = 漫库
  * main manifest 含 INTERNET 权限（release 构建不会合并 debug manifest）
  * minSdk = 23（兼容 Groovy 与 Kotlin DSL 两种模板写法）

用法：python3 scripts/patch_android.py app/android
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

APP_ID = "com.bilibilicsg.manku"
LABEL = "漫库"
MIN_SDK = 23


def patch_gradle(path: Path) -> bool:
    text = path.read_text(encoding="utf-8")
    original = text

    # applicationId / namespace（Groovy: applicationId "x"；KTS: applicationId = "x"）
    for key in ("applicationId", "namespace"):
        text = re.sub(
            rf'({key}\s*=?\s*")[^"]*(")',
            rf"\g<1>{APP_ID}\g<2>",
            text,
        )

    # minSdk：Groovy `minSdkVersion flutter.minSdkVersion` / KTS `minSdk = flutter.minSdkVersion`
    new_text, n = re.subn(
        r"minSdk(?:Version)?\s*=?\s*flutter\.minSdkVersion",
        f"minSdk = {MIN_SDK}",
        text,
    )
    if n == 0:
        new_text, n = re.subn(
            r"minSdk(?:Version)?\s*=?\s*\d+",
            f"minSdk = {MIN_SDK}",
            text,
        )
    if n == 0:
        # 兜底：插到 defaultConfig 里
        new_text, n = re.subn(
            r"(defaultConfig\s*\{)",
            rf"\g<1>\n        minSdk = {MIN_SDK}",
            text,
            count=1,
        )
    text = new_text
    if n == 0:
        raise SystemExit(f"[patch] {path}: 找不到 minSdk 可改写")

    if text != original:
        path.write_text(text, encoding="utf-8")
        print(f"[patch] 已更新 {path}")
    else:
        print(f"[patch] 无需改动 {path}")
    return True


def patch_manifest(path: Path) -> bool:
    text = path.read_text(encoding="utf-8")
    new_text, n = re.subn(
        r'android:label="[^"]*"', f'android:label="{LABEL}"', text, count=1
    )
    if n == 0:
        raise SystemExit(f"[patch] {path}: 找不到 android:label")

    # release 构建不含 debug/profile manifest，联网权限必须写进 main manifest
    if "android.permission.INTERNET" not in new_text:
        new_text = re.sub(
            r"(<manifest[^>]*>)",
            r'\g<1>\n    <uses-permission android:name="android.permission.INTERNET"/>',
            new_text,
            count=1,
        )

    if new_text != text:
        path.write_text(new_text, encoding="utf-8")
        print(f"[patch] 已更新 {path}")
    else:
        print(f"[patch] 无需改动 {path}")
    return True


def main() -> int:
    if len(sys.argv) != 2:
        print(__doc__)
        return 2
    android = Path(sys.argv[1]).resolve()
    if not android.is_dir():
        raise SystemExit(f"[patch] android 目录不存在：{android}")

    gradle_files = [
        p
        for p in (android / "app" / "build.gradle", android / "app" / "build.gradle.kts")
        if p.is_file()
    ]
    if not gradle_files:
        raise SystemExit(f"[patch] {android}/app 下没有 build.gradle(.kts)")

    for p in gradle_files:
        patch_gradle(p)

    manifest = android / "app" / "src" / "main" / "AndroidManifest.xml"
    if not manifest.is_file():
        raise SystemExit(f"[patch] manifest 不存在：{manifest}")
    patch_manifest(manifest)

    # 最终校验，防止改漏
    gradle_text = "\n".join(p.read_text(encoding="utf-8") for p in gradle_files)
    manifest_text = manifest.read_text(encoding="utf-8")
    problems = []
    if f'applicationId = "{APP_ID}"' not in gradle_text and f'applicationId "{APP_ID}"' not in gradle_text:
        problems.append(f"applicationId != {APP_ID}")
    if re.search(r"minSdk(?:Version)?\s*=?\s*(?:flutter\.minSdkVersion|\d+)", gradle_text) and not re.search(
        rf"minSdk(?:Version)?\s*=?\s*{MIN_SDK}\b", gradle_text
    ):
        problems.append(f"minSdk != {MIN_SDK}")
    if f'android:label="{LABEL}"' not in manifest_text:
        problems.append(f'android:label != "{LABEL}"')
    if "android.permission.INTERNET" not in manifest_text:
        problems.append("main manifest 缺 INTERNET 权限")
    if problems:
        raise SystemExit("[patch] 校验失败：" + "；".join(problems))

    print("[patch] OK: applicationId=%s, label=%s, minSdk=%d" % (APP_ID, LABEL, MIN_SDK))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
