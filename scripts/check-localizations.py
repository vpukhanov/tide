#!/usr/bin/env python3
"""Fail when a user-facing app string is missing a supported localization."""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CATALOGS = [
    ROOT / "Tide/Localizable.xcstrings",
    ROOT / "Tide/InfoPlist.xcstrings",
    ROOT / "Tide/AppShortcuts.xcstrings",
    ROOT / "TideWidget/Localizable.xcstrings",
    ROOT / "TideWidget/InfoPlist.xcstrings",
    ROOT / "Packages/TideShared/Sources/TideShared/Resources/Localizable.xcstrings",
]
SOURCE_ROOTS = [
    ROOT / "Tide",
    ROOT / "TideWidget",
    ROOT / "Packages/TideShared/Sources",
]
SKIP_KEYS = {"", "%@"}
STRING_LITERAL = r'"((?:\\.|[^"\\])*)"'
STRING_RE = re.compile(STRING_LITERAL)

EXTRACTORS = [
    re.compile(rf"String\(localized:\s*{STRING_LITERAL}"),
    re.compile(rf"(?<!String\()localized\(\s*{STRING_LITERAL}"),
    re.compile(rf"LocalizedStringResource\s*=\s*{STRING_LITERAL}"),
    re.compile(rf"IntentDescription\(\s*{STRING_LITERAL}"),
    re.compile(
        rf"(?:Text|Button|Label|Toggle|LabeledContent|navigationTitle|"
        rf"TideSectionTitle|SettingsSection|SettingsLabel|DatePicker|Picker|"
        rf"TextField|ProgressView|SharePreview|trendStatus|exportStatus|"
        rf"doseField|arrow|reminderNotice|confirmationDialog)\(\s*{STRING_LITERAL}"
    ),
    re.compile(rf"accessibility(?:Label|Hint|Value)\(\s*{STRING_LITERAL}"),
    re.compile(rf"accessibility(?:Label|Hint|Value)\(\s*Text\(\s*{STRING_LITERAL}"),
    re.compile(rf"accessibility(?:Label|Hint|Value)\(\s*[^\n]*\?\s*Text\(\s*{STRING_LITERAL}"),
    re.compile(rf"accessibility(?:Label|Hint|Value)\(\s*[^\n]*:\s*Text\(\s*{STRING_LITERAL}"),
    re.compile(rf"@Parameter\([^)]*(?:title|description):\s*{STRING_LITERAL}"),
    re.compile(rf"@Property\(\s*title:\s*{STRING_LITERAL}"),
    re.compile(rf"requestValueDialog:\s*{STRING_LITERAL}"),
    re.compile(rf"\.alert\(\s*(?:[^,\n]*\?\?\s*)?{STRING_LITERAL}"),
    re.compile(rf"dialog:\s*(?:IntentDialog\(\s*)?{STRING_LITERAL}"),
    re.compile(rf"configurationDisplayName\(\s*{STRING_LITERAL}"),
    re.compile(rf"\.description\(\s*{STRING_LITERAL}"),
    re.compile(rf"TypeDisplayRepresentation\s*=\s*{STRING_LITERAL}"),
    re.compile(rf"Summary\(\s*{STRING_LITERAL}"),
    re.compile(rf"accessibilityInputLabels\(\s*\[\s*Text\(\s*{STRING_LITERAL}"),
    re.compile(rf"(?:detail|actionTitle):\s*{STRING_LITERAL}"),
    re.compile(rf"permissionMessage\s*=\s*{STRING_LITERAL}"),
]
CASE_LITERAL = re.compile(rf"(?m)^\s*(?:case [^:\n]+:|[?:])\s*{STRING_LITERAL}")
RESOURCE_LITERAL = re.compile(rf"(?m)^\s*{STRING_LITERAL}\s*$")
DISPLAY_CASE_LITERAL = re.compile(rf":\s*{STRING_LITERAL}")
DEFAULT_BUNDLE_SOURCES = {
    "Packages/TideShared/Sources/TideShared/AppIntents/OpenCheckInIntent.swift": (
        ROOT / "Tide/Localizable.xcstrings",
        ROOT / "TideWidget/Localizable.xcstrings",
    ),
    "Packages/TideShared/Sources/TideShared/AppIntents/CheckInRoute.swift": (
        ROOT / "Tide/Localizable.xcstrings",
    ),
}


def supported_languages() -> list[str]:
    text = (ROOT / "Tide.xcodeproj/project.pbxproj").read_text()
    match = re.search(r"knownRegions = \((.*?)\);", text, re.S)
    if not match:
        raise SystemExit("Could not read knownRegions from Tide.xcodeproj.")
    languages = []
    for raw in match.group(1).split(","):
        language = raw.strip().strip('"')
        if language and language != "Base":
            languages.append(language)
    if "en" not in languages or "ru" not in languages:
        raise SystemExit(f"Expected English and Russian in knownRegions, found {languages}.")
    return languages


def interpolations(literal: str) -> list[tuple[int, int, str]]:
    spans = []
    i = 0
    while i < len(literal) - 1:
        if literal[i] == "\\" and literal[i + 1] == "(":
            depth = 1
            j = i + 2
            while j < len(literal) and depth:
                if literal[j] == "(":
                    depth += 1
                elif literal[j] == ")":
                    depth -= 1
                j += 1
            spans.append((i, j, literal[i + 2 : j - 1]))
            i = j
            continue
        i += 1
    return spans


def catalog_key(literal: str) -> str:
    pieces = []
    last = 0
    for start, end, expr in interpolations(literal):
        pieces.append(literal[last:start])
        parameter = re.fullmatch(r"\\\.\$([A-Za-z_][A-Za-z0-9_]*)", expr.strip())
        if parameter:
            pieces.append("${" + parameter.group(1) + "}")
        else:
            pieces.append("%lld" if interpolation_is_int(expr) else "%@")
        last = end
    pieces.append(literal[last:])
    key = "".join(pieces)
    return key.replace(r"\'", "'").replace(r"\"", '"')


def interpolation_is_int(expr: str) -> bool:
    stripped = expr.strip()
    if stripped in {"$0", "hours", "remainder", "startDay", "endDay", "minutes"}:
        return True
    if stripped.startswith("Int(") or stripped.endswith(".count"):
        return True
    return bool(re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*", stripped) and stripped in {
        "hours", "remainder", "startDay", "endDay", "minutes", "value", "amount", "count",
        "answeredCount"
    })


def looks_like_copy(value: str) -> bool:
    if value in SKIP_KEYS:
        return False
    if re.fullmatch(r"[a-z0-9]+(?:\.[a-z0-9]+)+", value):
        return False
    return bool(re.search(r"[A-Za-z]", value))


def localization_unit(entry: dict, language: str) -> dict | None:
    localization = (entry.get("localizations") or {}).get(language)
    if not localization:
        return None
    if "stringUnit" in localization:
        return localization["stringUnit"]
    variations = localization.get("variations") or {}
    plural = variations.get("plural") or {}
    other = plural.get("other") or plural.get("one")
    if other and "stringUnit" in other:
        return other["stringUnit"]
    return None


def has_translation(entry: dict, language: str, source_language: str) -> bool:
    localization = (entry.get("localizations") or {}).get(language) or {}
    plural = ((localization.get("variations") or {}).get("plural") or {})
    if plural:
        required = {"one", "other"} if language == "en" else {"one", "few", "many", "other"}
        return required.issubset(plural) and all(
            (plural[form].get("stringUnit") or {}).get("state") == "translated"
            and (plural[form].get("stringUnit") or {}).get("value")
            for form in required
        )
    if language == source_language:
        unit = localization_unit(entry, language)
        if unit is None:
            return True
        return unit.get("state") in {"translated", "new"} and bool(unit.get("value"))
    unit = localization_unit(entry, language)
    return bool(unit and unit.get("state") == "translated" and unit.get("value"))


def load_catalogs() -> dict[Path, dict]:
    return {path: json.loads(path.read_text()) for path in CATALOGS}


def catalogs_for_source(relative: str) -> list[Path]:
    if relative.startswith("TideWidget/"):
        return [ROOT / "TideWidget/Localizable.xcstrings"]
    if relative.startswith("Packages/TideShared/"):
        catalogs = [ROOT / "Packages/TideShared/Sources/TideShared/Resources/Localizable.xcstrings"]
        catalogs.extend(DEFAULT_BUNDLE_SOURCES.get(relative, ()))
        return catalogs
    return [ROOT / "Tide/Localizable.xcstrings"]


def return_line_literals(text: str) -> list[str]:
    found: list[str] = []
    for line in text.splitlines():
        if re.search(r"\breturn\b", line):
            found.extend(STRING_RE.findall(line))
    return found


def extract_source_keys() -> dict[str, list[str]]:
    found: dict[str, list[str]] = {}
    for root in SOURCE_ROOTS:
        for path in root.rglob("*.swift"):
            text = path.read_text()
            relative = str(path.relative_to(ROOT))
            literals: list[str] = []
            for pattern in EXTRACTORS:
                literals.extend(pattern.findall(text))
            if any(token in text for token in (
                "LocalizedStringResource",
                "LocalizedStringKey",
                "localizedStringResource",
            )):
                literals.extend(CASE_LITERAL.findall(text))
                literals.extend(RESOURCE_LITERAL.findall(text))
                literals.extend(return_line_literals(text))
            if "caseDisplayRepresentations" in text:
                literals.extend(DISPLAY_CASE_LITERAL.findall(text))
            for literal in literals:
                if "verbatim:" in literal:
                    continue
                key = catalog_key(literal)
                if looks_like_copy(key):
                    found.setdefault(key, []).append(relative)
    return found


def main() -> int:
    languages = supported_languages()
    catalogs = load_catalogs()
    problems: list[str] = []

    for path, data in catalogs.items():
        source = data.get("sourceLanguage") or "en"
        relative = path.relative_to(ROOT)
        if path.name == "AppShortcuts.xcstrings":
            continue
        for key, entry in (data.get("strings") or {}).items():
            if key in SKIP_KEYS or entry.get("extractionState") == "stale":
                continue
            if path.name != "InfoPlist.xcstrings" and not looks_like_copy(key):
                continue
            for language in languages:
                if not has_translation(entry, language, source):
                    problems.append(
                        f"{relative}: {key!r} is missing a {language} localization"
                    )

    source_keys = extract_source_keys()
    for key, files in sorted(source_keys.items()):
        for relative in sorted(set(files)):
            for catalog_path in catalogs_for_source(relative):
                data = catalogs[catalog_path]
                source = data.get("sourceLanguage") or "en"
                entry = (data.get("strings") or {}).get(key)
                catalog_relative = catalog_path.relative_to(ROOT)
                if entry is None:
                    problems.append(
                        f"{relative}: user-facing string {key!r} is missing from {catalog_relative}"
                    )
                    continue
                if entry.get("extractionState") == "stale":
                    problems.append(
                        f"{relative}: user-facing string {key!r} is marked stale in {catalog_relative}"
                    )
                    continue
                for language in languages:
                    if not has_translation(entry, language, source):
                        problems.append(
                            f"{relative}: user-facing string {key!r} is missing a {language} localization in {catalog_relative}"
                        )

    if problems:
        print("Localization check failed:", file=sys.stderr)
        for problem in problems:
            print(f"  {problem}", file=sys.stderr)
        return 1

    print("User-facing strings have English and Russian localizations.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
