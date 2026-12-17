#!/usr/bin/env python3
"""Check that the QField internals used by Pen Sketch and Vertex Tuner still exist.

Usage:
  python3 tools/qfield-compat/check.py --qfield <QField source dir> [--version v4.5.0]
                                       [--report report.md] [--plugins-dir .]

Reads checks.toml next to this script, searches the QField source tree for each
name, and writes a Markdown report (Japanese, for the repository owner).
Exit code: 0 = all required items found, 1 = something required is missing,
2 = usage or manifest error.
"""
import argparse
import fnmatch
import os
import re
import sys
import tomllib
from pathlib import Path

HERE = Path(__file__).resolve().parent

DEFAULT_FILES = {
    "contextProperty": "*.cpp",
    "singleton": "*.cpp",
    "objectName": "*.qml",
    "qmlProperty": "*.qml",
    "qmlFunction": "*.qml",
    "qmlState": "*.qml",
    "qProperty": "*.h",
    "invokable": "*.h",
    "signal": "*.h",
    "imageProvider": "*.cpp",
    "text": ["*.cpp", "*.h", "*.qml"],
    "regex": ["*.cpp", "*.h", "*.qml"],
}

PATTERNS = {
    "contextProperty": r'setContextProperty\(\s*(?:QStringLiteral\(\s*|QLatin1String\(\s*)?"{n}"',
    "singleton": r'(?:REGISTER_SINGLETON|qmlRegisterSingleton\w*)\s*(?:<[^>]*>)?\s*\([^;]*"{n}"',
    "objectName": r'objectName\s*:\s*"{n}"',
    "qmlProperty": r'\bproperty\s+(?:alias|[\w.<>]+)\s+{n}\b',
    "qmlFunction": r'\bfunction\s+{n}\s*\(',
    "qmlState": r'\bname\s*:\s*"{n}"',
    "qProperty": r'Q_PROPERTY\(\s*[^)]*?[\s*&]{n}\s+(?:READ|MEMBER)\b',
    "invokable": r'Q_INVOKABLE[^;{{}}]*?[\s*&]{n}\s*\(',
    "signal": r'(?:\bNOTIFY\s+{n}\b|\bvoid\s+{n}\s*\()',
    "imageProvider": r'addImageProvider\(\s*(?:QLatin1String\(\s*|QStringLiteral\(\s*)?"{n}"',
    "text": None,
    "regex": None,
}

SKIP_DIRS = {".git", "vcpkg", "i18n", "fastlane", "docs", "doc", "node_modules", "3rdparty", "external"}
EXTS = {".cpp", ".h", ".qml"}


def load_sources(root: Path):
    """Return {relative posix path (lowercase): (relative path, text)}."""
    out = {}
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = [d for d in dirnames if d not in SKIP_DIRS]
        for fn in filenames:
            p = Path(dirpath) / fn
            if p.suffix.lower() not in EXTS:
                continue
            rel = p.relative_to(root).as_posix()
            try:
                out[rel.lower()] = (rel, p.read_text(encoding="utf-8", errors="replace"))
            except OSError:
                pass
    return out


def match_files(sources, globs):
    if isinstance(globs, str):
        globs = [globs]
    globs = [g.lower() for g in globs]
    return [v for k, v in sources.items() if any(fnmatch.fnmatchcase(k, g) for g in globs)]


def find(files, kind, name):
    if kind == "text":
        rx = re.compile(re.escape(name))
    elif kind == "regex":
        rx = re.compile(name)
    else:
        rx = re.compile(PATTERNS[kind].format(n=re.escape(name)))
    hits = []
    for rel, text in files:
        m = rx.search(text)
        if m:
            line = text.count("\n", 0, m.start()) + 1
            hits.append(f"{rel}:{line}")
    return hits


def plugin_object_names(plugins_dir: Path):
    """objectNames the plugins look up with findItemByObjectName("...")."""
    names = {}
    for qml in sorted(plugins_dir.glob("*/main.qml")):
        for m in re.finditer(r'findItemByObjectName\(\s*"([^"]+)"', qml.read_text(encoding="utf-8")):
            names.setdefault(m.group(1), set()).add(qml.parent.name)
    return names


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--qfield", required=True, help="QField source directory")
    ap.add_argument("--version", default="", help="QField tag being checked (for the report)")
    ap.add_argument("--manifest", default=str(HERE / "checks.toml"))
    ap.add_argument("--report", default="", help="write the Markdown report here")
    ap.add_argument("--plugins-dir", default=str(HERE.parent.parent), help="repository root with */main.qml")
    a = ap.parse_args()

    try:
        manifest = tomllib.loads(Path(a.manifest).read_text(encoding="utf-8"))
    except (OSError, tomllib.TOMLDecodeError) as e:
        print(f"manifest error: {e}", file=sys.stderr)
        return 2
    root = Path(a.qfield)
    if not root.is_dir():
        print(f"not a directory: {root}", file=sys.stderr)
        return 2

    sources = load_sources(root)
    baseline = manifest.get("baseline", "")
    missing, warnings, rows = [], [], []
    total = 0
    checked_object_names = set()

    for g in manifest.get("group", []):
        kind = g.get("kind")
        if kind not in PATTERNS:
            print(f"unknown kind {kind!r} in group {g.get('title')!r}", file=sys.stderr)
            return 2
        required = g.get("required", True)
        plugins = "/".join(g.get("plugins", []))
        files = match_files(sources, g.get("files", DEFAULT_FILES[kind]))
        for name in g.get("names", []):
            total += 1
            if kind == "objectName":
                checked_object_names.add(name)
            hits = find(files, kind, name) if files else []
            if hits:
                rows.append(f"| ✅ | {g['title']} | `{name}` | {plugins} | `{hits[0]}` |")
                continue
            why = "ファイルが見つからない(名前が変わった?)" if not files else "見つからない"
            rows.append(f"| {'❌' if required else '⚠️'} | {g['title']} | `{name}` | {plugins} | {why} |")
            (missing if required else warnings).append(f"{g['title']}: `{name}`({plugins}、{why})")

    # objectNames used by the plugins but not in the manifest
    for name, users in sorted(plugin_object_names(Path(a.plugins_dir)).items()):
        if name not in checked_object_names:
            warnings.append(f"一覧に無い objectName `{name}` を {'/'.join(sorted(users))} が使っている。checks.toml に足す")

    ver = a.version or "(版の指定なし)"
    lines = [f"## QField {ver} の静的チェック", ""]
    if missing:
        lines.append(f"**❌ {len(missing)} 件が見つかりません**(全 {total} 件)。ps / vt が動かない可能性があります。")
    else:
        lines.append(f"**✅ 全 {total} 件が見つかりました。**名前は残っています(動きが変わっていないかは実機で確認)。")
    lines.append("")
    if missing:
        lines += ["### 見つからないもの", ""] + [f"- {m}" for m in missing] + [""]
    if warnings:
        lines += ["### 注意", ""] + [f"- {w}" for w in warnings] + [""]
    if baseline and a.version and baseline != a.version:
        lines += [f"実機確認済みの版 {baseline} からの差分: https://github.com/opengisch/QField/compare/{baseline}...{a.version}", ""]
    lines += ["<details><summary>全項目</summary>", "", "| | 種類 | 名前 | 使う側 | 場所 |", "|---|---|---|---|---|"]
    lines += rows + ["", "</details>", ""]
    report = "\n".join(lines)

    print(report)
    if a.report:
        Path(a.report).write_text(report, encoding="utf-8")
    return 1 if missing else 0


if __name__ == "__main__":
    sys.exit(main())
