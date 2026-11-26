#!/usr/bin/env python3
"""Токены дизайн-системы sra4 → Swift.

Читает Resources/Theme/tokens.json (копия tokens.json из дизайн-системы, стиль H «Терминал»)
и пишет Sources/Vaqlo/Theme/Tokens.swift: цвета светлой и тёмной темы, отступы, радиусы,
размеры, тени и стили текста. Типы, которыми пользуется файл (RGBA, TypeStyle, ShadowStyle),
описаны руками в Sources/Vaqlo/Theme/Theme.swift.

Запуск из корня recorder:
  scripts/gen_theme.py          — перегенерировать
  scripts/gen_theme.py --check  — только сверить; код выхода 1, если Tokens.swift устарел
"""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SOURCE = ROOT / "Resources" / "Theme" / "tokens.json"
TARGET = ROOT / "Sources" / "Vaqlo" / "Theme" / "Tokens.swift"

# Токены только для макетов: в приложении это рисует macOS.
SKIP = {
    "case": "рабочий стол вокруг окна",
    "menubar": "строка меню и уведомления",
    "win-shadow": "тень окна",
}
# Начертания в Resources/Fonts: у Plex Sans и Pixelify — именованные экземпляры переменного файла.
WEIGHTS = {"sans": {400, 500, 600, 700}, "mono": {400, 500, 600}, "pixel": {400, 500, 600, 700}}
FAMILIES = set(WEIGHTS)


def fail(message: str) -> None:
    sys.exit(f"gen_theme: {message}")


def camel(name: str, prefix: str = "", lead: str = "") -> str:
    """`r-chip` → `chip` (prefix `r-`), `line-soft` → `lineSoft`, `space-2` → `s2` (lead `s`)."""
    if prefix:
        if not name.startswith(prefix):
            fail(f"{name}: ожидался префикс {prefix}")
        name = name[len(prefix):]
    parts = name.split("-")
    out = lead + parts[0] + "".join(p[:1].upper() + p[1:] for p in parts[1:])
    if not re.fullmatch(r"[a-z][A-Za-z0-9]*", out):
        fail(f"{name}: не получилось имя для Swift ({out})")
    return out


def px(value: str) -> float:
    m = re.fullmatch(r"(-?\d*\.?\d+)(px)?", value.strip())
    if not m:
        fail(f"не размер: {value!r}")
    return float(m.group(1))


def num(value: float) -> str:
    """Число для Swift без лишних нулей: 2, 12.5, 0.22."""
    text = f"{value:.4f}".rstrip("0").rstrip(".")
    return "0" if text == "-0" else text


def rgba(value: str) -> str:
    """`#rrggbb`, `#rgb`, `rgb(…)`, `rgba(…)` → `RGBA(0xRRGGBB[, alpha: a])`."""
    v = value.strip().lower()
    if m := re.fullmatch(r"#([0-9a-f]{6})", v):
        return f"RGBA(0x{m.group(1).upper()})"
    if m := re.fullmatch(r"#([0-9a-f]{3})", v):
        return f"RGBA(0x{''.join(c * 2 for c in m.group(1)).upper()})"
    if m := re.fullmatch(r"rgba?\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*(?:,\s*([\d.]+)\s*)?\)", v):
        r, g, b = (int(m.group(i)) for i in (1, 2, 3))
        if max(r, g, b) > 255:
            fail(f"компонент цвета больше 255: {value!r}")
        hex_value = f"0x{r:02X}{g:02X}{b:02X}"
        alpha = float(m.group(4)) if m.group(4) is not None else 1.0
        return f"RGBA({hex_value})" if alpha == 1.0 else f"RGBA({hex_value}, alpha: {num(alpha)})"
    fail(f"не цвет: {value!r}")


def themed(value) -> tuple:
    """Значение токена → (светлое, тёмное). Строка — одно значение для обеих тем."""
    if isinstance(value, str):
        return value, value
    if isinstance(value, dict) and set(value) == {"light", "dark"}:
        return value["light"], value["dark"]
    fail(f"ожидались light и dark: {value!r}")


def comment(text: str, indent: str = "    ") -> list:
    return [f"{indent}/// {line}" for line in text.strip().splitlines() if line.strip()] if text else []


def split_layers(value: str) -> list:
    """Запятые внутри `rgba(…)` не делят тень на слои."""
    layers, depth, current = [], 0, ""
    for ch in value:
        depth += (ch == "(") - (ch == ")")
        if ch == "," and depth == 0:
            layers.append(current.strip())
            current = ""
        else:
            current += ch
    layers.append(current.strip())
    return layers


def shadow_layer(layer: str) -> tuple:
    """`0 10px 20px rgba(…)` → ((x, y, blur, spread), цвет)."""
    m = re.fullmatch(r"((?:-?\d*\.?\d+(?:px)?\s+){2,4})(.+)", layer.strip())
    if not m:
        fail(f"не тень: {layer!r}")
    lengths = [px(p) for p in m.group(1).split()] + [0.0, 0.0]
    return tuple(lengths[:4]), m.group(2)


def colors(tokens: list) -> list:
    lines = ["/// Цвета: у каждого токена светлое и тёмное значение, macOS выбирает по оформлению окна.",
             "enum Palette {"]
    names = []
    for token in tokens:
        name = token["name"]
        if name in SKIP:
            lines.append(f"    // {name} — нет в приложении: {SKIP[name]} от macOS.")
            continue
        light, dark = themed(token["value"])
        lines += comment(token.get("usage", ""))
        lines.append(f'    static let {camel(name)} = Color.token("{name}", light: {rgba(light)}, dark: {rgba(dark)})')
        names.append(name)
    lines += ["", "    /// Все цвета по порядку дизайн-системы — для витрины.",
              "    static let all: [(name: String, color: Color)] = ["]
    lines += [f'        ("{name}", {camel(name)}),' for name in names]
    return lines + ["    ]", "}"]


def lengths(title: str, enum: str, prefix: str, tokens: list) -> list:
    lines = [f"/// {title}", f"enum {enum} {{"]
    for token in tokens:
        lines += comment(token.get("usage", ""))
        name = camel(token["name"], prefix, lead="s" if enum == "Space" else "")
        lines.append(f"    static let {name}: CGFloat = {num(px(token['value']))}")
    return lines + ["}"]


def shadows(tokens: list) -> list:
    lines = ["/// Тени. Геометрия у тем общая, цвет у каждого слоя свой для светлой и тёмной.",
             "enum Shadows {"]
    for token in tokens:
        name = token["name"]
        if name in SKIP:
            lines.append(f"    // {name} — нет в приложении: {SKIP[name]} от macOS.")
            continue
        light, dark = (split_layers(v) for v in themed(token["value"]))
        if len(light) != len(dark):
            fail(f"{name}: у тем разное число слоёв")
        lines += comment(token.get("usage", ""))
        lines.append(f"    static let {camel(name.removesuffix('-shadow'))} = ShadowStyle([")
        for index, (l, d) in enumerate(zip(light, dark)):
            (geometry, light_color), (dark_geometry, dark_color) = shadow_layer(l), shadow_layer(d)
            if geometry != dark_geometry:
                fail(f"{name}: у тем разная геометрия слоя {index}")
            x, y, blur, spread = (num(v) for v in geometry)
            lines.append(f"        ShadowLayer(x: {x}, y: {y}, blur: {blur}, spread: {spread}, "
                         f'color: .token("{name}.{index}", light: {rgba(light_color)}, dark: {rgba(dark_color)})),')
        lines.append("    ])")
    return lines + ["}"]


def typography(spec: dict) -> list:
    families = spec["families"]
    if set(families) != FAMILIES:
        fail(f"семейства шрифтов: ожидались {sorted(FAMILIES)}, в tokens.json {sorted(families)}")
    lines = ["/// Семейства шрифтов; значение — начало PostScript-имени начертания (`IBMPlexSans-SemiBold`).",
             "enum FontFamily: String {"]
    for key in ("sans", "mono", "pixel"):
        stack = families[key]
        first = re.match(r'\s*"([^"]+)"', stack)
        if not first:
            fail(f"{key}: первым в стеке должно быть имя шрифта в кавычках")
        lines += comment(stack)
        lines.append(f'    case {key} = "{first.group(1).replace(" ", "")}"')
    lines += ["}", "", "extension TypeStyle {"]
    for group in spec["groups"]:
        family = group["family"]
        if family not in FAMILIES:
            fail(f"группа {group['name']}: неизвестное семейство {family}")
        lines.append(f"    // {group['name']}")
        for style in group["styles"]:
            weight = int(style["fontWeight"])
            if weight not in WEIGHTS[family]:
                fail(f"{style['name']}: начертания {weight} нет в бандле")
            tracking = style.get("letterSpacing", "0em")
            m = re.fullmatch(r"(-?\d*\.?\d+)em", tracking)
            if not m:
                fail(f"{style['name']}: letterSpacing ожидается в em, а не {tracking!r}")
            lines += comment(style.get("usage", ""))
            lines.append(f"    static let {camel(style['name'])} = TypeStyle(family: .{family}, "
                         f"size: {num(px(style['fontSize']))}, lineHeight: {num(px(style['lineHeight']))}, "
                         f"weight: {weight}, trackingEm: {num(float(m.group(1)))})")
    return lines + ["}"]


def render(tokens: dict) -> str:
    out = [
        "// Сгенерировано scripts/gen_theme.py из Resources/Theme/tokens.json — руками не править.",
        f"// Дизайн-система {tokens['name']}, версия токенов {tokens['version']}. "
        "Правка: tokens.json из дизайн-системы → Resources/Theme → scripts/gen_theme.py.",
        "",
        "import SwiftUI",
        "",
    ]
    sections = [
        colors(tokens["color"]["tokens"]),
        lengths("Отступы, pt.", "Space", "space-", tokens["spacing"]["tokens"]),
        lengths("Радиусы скругления, pt.", "Radius", "r-", tokens["radius"]["tokens"]),
        lengths("Размеры каркаса и элементов, pt.", "Metrics", "size-", tokens["size"]["tokens"]),
        shadows(tokens["shadow"]["tokens"]),
        typography(tokens["type"]),
    ]
    for section in sections:
        out += section + [""]
    return "\n".join(out).rstrip() + "\n"


def main() -> None:
    text = render(json.loads(SOURCE.read_text()))
    if "--check" in sys.argv[1:]:
        if not TARGET.exists() or TARGET.read_text() != text:
            sys.exit(f"gen_theme: {TARGET.relative_to(ROOT)} устарел — запустите scripts/gen_theme.py")
        print("gen_theme: Tokens.swift совпадает с tokens.json")
        return
    TARGET.write_text(text)
    print(f"gen_theme: записан {TARGET.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
