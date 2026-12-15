#!/usr/bin/env python3
"""Apply SDOdesk branding to a clean RustDesk checkout at build time.

This script intentionally contains no SDOdesk server address, API endpoint, or
server key. Those values are installed separately by the deployment BAT.
"""

from __future__ import annotations

import pathlib
import re
import shutil
import sys


ROOT = pathlib.Path.cwd()
BRAND = ROOT / "brand"
COMPANY = "ГАУ КО «Содействие детскому отдыху»"
APP = "SDOdesk"


def read(path: str) -> str:
    p = ROOT / path
    if not p.is_file():
        raise SystemExit(f"required source file missing: {path}")
    return p.read_text(encoding="utf-8")


def write(path: str, value: str) -> None:
    (ROOT / path).write_text(value, encoding="utf-8")


def replace_once(path: str, pattern: str, replacement: str) -> None:
    source = read(path)
    result, count = re.subn(pattern, replacement, source, count=1)
    if count != 1:
        raise SystemExit(f"branding pattern not found exactly once in {path}: {pattern}")
    write(path, result)


def replace_all(path: str, old: str, new: str) -> None:
    source = read(path)
    if old not in source:
        raise SystemExit(f"branding text not found in {path}: {old}")
    write(path, source.replace(old, new))


def copy_asset(source: str, destination: str) -> None:
    src = BRAND / source
    if not src.is_file():
        raise SystemExit(f"branding asset missing: {src}")
    shutil.copyfile(src, ROOT / destination)


# The linked hbb_common source is checked out recursively by Actions.
replace_once(
    "libs/hbb_common/src/config.rs",
    r'APP_NAME: RwLock<String> = RwLock::new\("RustDesk"\.to_owned\(\)\)',
    'APP_NAME: RwLock<String> = RwLock::new("SDOdesk".to_owned())',
)

replace_once(
    "Cargo.toml",
    r'description = "RustDesk Remote Desktop"',
    'description = "SDOdesk Remote Desktop"',
)
replace_once(
    "Cargo.toml",
    r'LegalCopyright = "[^"]*"',
    f'LegalCopyright = "Copyright © 2026 {COMPANY}. All rights reserved."',
)
replace_once("Cargo.toml", r'ProductName = "RustDesk"', 'ProductName = "SDOdesk"')
replace_once(
    "Cargo.toml",
    r'FileDescription = "RustDesk Remote Desktop"',
    'FileDescription = "SDOdesk Remote Desktop"',
)

replace_once(
    "flutter/windows/runner/Runner.rc",
    r'VALUE "CompanyName", "[^"]*"',
    f'VALUE "CompanyName", "{COMPANY}"',
)
replace_once(
    "flutter/windows/runner/Runner.rc",
    r'VALUE "FileDescription", "[^"]*"',
    'VALUE "FileDescription", "SDOdesk Remote Desktop"',
)
replace_once(
    "flutter/windows/runner/Runner.rc",
    r'VALUE "LegalCopyright", "[^"]*"',
    f'VALUE "LegalCopyright", "Copyright © 2026 {COMPANY}. All rights reserved."',
)
replace_once(
    "flutter/windows/runner/Runner.rc",
    r'VALUE "ProductName", "RustDesk"',
    'VALUE "ProductName", "SDOdesk"',
)

replace_once("flutter/macos/Runner/Configs/AppInfo.xcconfig", r'PRODUCT_NAME = RustDesk', "PRODUCT_NAME = SDOdesk")
replace_once(
    "flutter/macos/Runner/Configs/AppInfo.xcconfig",
    r'PRODUCT_BUNDLE_IDENTIFIER = .*',
    "PRODUCT_BUNDLE_IDENTIFIER = ru.gausdo.sdodesk",
)
replace_once(
    "flutter/macos/Runner/Configs/AppInfo.xcconfig",
    r'PRODUCT_COPYRIGHT = .*',
    f"PRODUCT_COPYRIGHT = Copyright © 2026 {COMPANY}. All rights reserved.",
)
replace_once(
    "flutter/macos/Runner/Info.plist",
    r'<string>rustdesk</string>',
    '<string>sdodesk</string>',
)
replace_all("build.py", "RustDesk.app", "SDOdesk.app")

replace_all("flutter/lib/common.dart", "0071FF", "496C54")

entry = re.compile(r'(\(\s*"(?:[^"\\]|\\.)*"\s*,\s*")((?:[^"\\]|\\.)*)("\s*\))')
for language in ("en", "ru"):
    path = f"src/lang/{language}.rs"
    source = read(path)

    def brand_translation(match: re.Match[str]) -> str:
        key_match = re.match(r'\(\s*"((?:[^"\\]|\\.)*)"', match.group(1))
        if key_match and key_match.group(1) == "powered_by_me":
            return match.group(0)
        return match.group(1) + match.group(2).replace("RustDesk", APP) + match.group(3)

    result = entry.sub(brand_translation, source)
    if result == source:
        raise SystemExit(f"no language values patched in {path}")
    write(path, result)

copy_asset("sdodesk.ico", "res/icon.ico")
copy_asset("sdodesk.ico", "flutter/windows/runner/resources/app_icon.ico")
copy_asset("sdodesk.png", "res/icon.png")
copy_asset("sdodesk.png", "res/mac-icon.png")
copy_asset("sdodesk-32.png", "res/32x32.png")
copy_asset("sdodesk-64.png", "res/64x64.png")
copy_asset("sdodesk-tray.ico", "res/tray-icon.ico")
copy_asset("sdodesk.icns", "flutter/macos/Runner/AppIcon.icns")

print("SDOdesk branding applied; deployment server settings were not changed.")
