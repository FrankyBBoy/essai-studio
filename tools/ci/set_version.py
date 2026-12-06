"""Fixe version/code (et éventuellement version/name) d'un preset de export_presets.cfg.

Utilisation :
  python3 tools/ci/set_version.py "Android Release"            -> affiche « code nom »
  python3 tools/ci/set_version.py "Android Release" 7 [0.1.2]  -> modifie le preset
"""

import re
import sys
from pathlib import Path

PRESETS = Path("export_presets.cfg")


def _options_span(text: str, preset_name: str) -> tuple[int, int]:
    """Début et fin de la section [preset.N.options] du preset nommé."""
    match = re.search(
        r'^\[preset\.(\d+)\]\s*\n(?:(?!^\[).*\n)*?name="' + re.escape(preset_name) + r'"\s*$',
        text,
        flags=re.MULTILINE,
    )
    if not match:
        raise SystemExit(f'preset "{preset_name}" introuvable')
    header = f"[preset.{match.group(1)}.options]"
    start = text.index(header)
    end = text.find("\n[", start + len(header))
    return start, len(text) if end == -1 else end


def set_version(text: str, preset_name: str, code: int, name: str | None) -> str:
    start, end = _options_span(text, preset_name)
    section = text[start:end]
    section, count = re.subn(r"^version/code=\d+$", f"version/code={code}", section, flags=re.MULTILINE)
    if count != 1:
        raise SystemExit("version/code introuvable dans le preset")
    if name:
        section, count = re.subn(r'^version/name=".*"$', f'version/name="{name}"', section, flags=re.MULTILINE)
        if count != 1:
            raise SystemExit("version/name introuvable dans le preset")
    return text[:start] + section + text[end:]


def read_version(text: str, preset_name: str) -> tuple[int, str]:
    start, end = _options_span(text, preset_name)
    section = text[start:end]
    code = int(re.search(r"^version/code=(\d+)$", section, flags=re.MULTILINE).group(1))
    name = re.search(r'^version/name="(.*)"$', section, flags=re.MULTILINE).group(1)
    return code, name


def main() -> None:
    if len(sys.argv) == 2:
        code, name = read_version(PRESETS.read_text(encoding="utf-8"), sys.argv[1])
        print(f"{code} {name}")
        return
    preset_name, code = sys.argv[1], int(sys.argv[2])
    name = sys.argv[3] if len(sys.argv) > 3 else None
    PRESETS.write_text(set_version(PRESETS.read_text(encoding="utf-8"), preset_name, code, name), encoding="utf-8")
    print(f'{preset_name} : version/code={code}' + (f', version/name="{name}"' if name else ""))


if __name__ == "__main__":
    main()
