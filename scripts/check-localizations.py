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

EXTRACTORS = [
    re.compile(rf"String\(localized:\s*{STRING_LITERAL}"),
    re.compile(rf"(?<!String\()localized\(\s*{STRING_LITERAL}"),
    re.compile(rf"LocalizedStringResource\s*=\s*{STRING_LITERAL}"),
    re.compile(rf"IntentDescription\(\s*{STRING_LITERAL}"),
    re.compile(rf"(?:Text|Button|Label|Toggle|LabeledContent|navigationTitle)\(\s*{STRING_LITERAL}"),
    re.compile(rf"accessibility(?:Label|Hint|Value)\(\s*{STRING_LITERAL}"),
    re.compile(rf"accessibility(?:Label|Hint|Value)\(\s*Text\(\s*{STRING_LITERAL}"),
    re.compile(rf"@Parameter\([^)]*(?:title|description):\s*{STRING_LITERAL}"),
    re.compile(rf"requestValueDialog:\s*{STRING_LITERAL}"),
]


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
        "hours", "remainder", "startDay", "endDay", "minutes", "value", "amount", "count"
    })


def looks_like_copy(value: str) -> bool:
    if value in SKIP_KEYS:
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


def catalog_entries(catalogs: dict[Path, dict]) -> dict[str, list[tuple[Path, dict, str]]]:
    entries: dict[str, list[tuple[Path, dict, str]]] = {}
    for path, data in catalogs.items():
        source = data.get("sourceLanguage") or "en"
        for key, entry in (data.get("strings") or {}).items():
            entries.setdefault(key, []).append((path, entry, source))
    return entries


def extract_source_keys() -> dict[str, list[str]]:
    found: dict[str, list[str]] = {}
    case_literal = re.compile(rf"case [^:]+:\s*{STRING_LITERAL}")
    for root in SOURCE_ROOTS:
        for path in root.rglob("*.swift"):
            text = path.read_text()
            relative = str(path.relative_to(ROOT))
            literals: list[str] = []
            for pattern in EXTRACTORS:
                literals.extend(pattern.findall(text))
            if path.name in {"JournalNoteCopy.swift", "PrepareCheckInIntent.swift"}:
                literals.extend(case_literal.findall(text))
            if "localizedStringResource" in text:
                literals.extend(case_literal.findall(text))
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
    entries = catalog_entries(catalogs)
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
        matches = entries.get(key)
        if not matches:
            problems.append(
                f"{files[0]}: user-facing string {key!r} is missing from the string catalogs"
            )
            continue
        live = [
            (path, entry, source)
            for path, entry, source in matches
            if entry.get("extractionState") != "stale"
        ]
        if not live:
            problems.append(
                f"{files[0]}: user-facing string {key!r} is marked stale in the string catalogs"
            )
            continue
        for language in languages:
            if not any(has_translation(entry, language, source) for _, entry, source in live):
                problems.append(
                    f"{files[0]}: user-facing string {key!r} is missing a {language} localization"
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
