#!/usr/bin/env python3
"""Проверка локализации Vaqlo.

- Каждый ключ основной таблицы, таблиц почты и оболочки переведён на русский, лишних ключей нет.
- Во всех языках строки одинаковые плейсхолдеры (`%@`, `%d`, `%.1f`, `%1$@`…):
  несовпадение роняет `String(format:)` прямо в интерфейсе.

Запуск: scripts/check_localization.py (из корня recorder). Код выхода 1 — есть проблемы.
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent / "Sources" / "Vaqlo"
LANGS = ["uk", "en", "fr", "es", "pt", "de", "it"]
LITERAL = r'"((?:[^"\\]|\\.)*)"'
SPEC = re.compile(r"%(?:\d+\$)?[-+ 0#]*\d*(?:\.\d+)?(?:l{0,2}|h{0,2})[@dDiuUxXoOfeEgGcCsSp]|%%")


def tr_table(path: pathlib.Path) -> dict:
    """`"key": t("uk", "en", …)` → {key: [7 строк]}."""
    src = path.read_text()
    table = {}
    for m in re.finditer(r'^\s+"([A-Za-z0-9_.]+)":\s*t\(', src, re.M):
        values, pos = [], m.end()
        for _ in LANGS:
            lit = re.compile(r"\s*" + LITERAL + r"\s*[,)]", re.S).match(src, pos)
            if not lit:
                sys.exit(f"{path.name}: не разобрал перевод ключа {m.group(1)}")
            values.append(lit.group(1))
            pos = lit.end()
        if m.group(1) in table:
            sys.exit(f"{path.name}: ключ {m.group(1)} повторяется")
        table[m.group(1)] = values
    return table


def plain_table(path: pathlib.Path, name: str) -> dict:
    """`static let <name>: [String: String] = [ "key": "строка", … ]` → {key: строка}."""
    src = path.read_text()
    block = re.search(r"static let " + name + r": \[String: String\] = \[(.*?)\n    \]", src, re.S)
    if not block:
        sys.exit(f"{path.name}: не нашёл таблицу {name}")
    pairs = re.findall(r'^\s+"([A-Za-z0-9_.]+)":\s*' + LITERAL + r",?\s*$", block.group(1), re.M)
    table = {}
    for key, value in pairs:
        if key in table:
            sys.exit(f"{path.name}: ключ {key} повторяется в {name}")
        table[key] = value
    return table


def check(label: str, base: dict, ru: dict) -> list:
    problems = []
    for key in base.keys() - ru.keys():
        problems.append(f"{label}: нет русского перевода для {key}")
    for key in ru.keys() - base.keys():
        problems.append(f"{label}: лишний русский ключ {key}")
    for key, values in base.items():
        expected = SPEC.findall(values[1])  # английский — эталон
        for lang, value in zip(LANGS, values):
            if SPEC.findall(value) != expected:
                problems.append(f"{label}: {key} [{lang}] плейсхолдеры {SPEC.findall(value)} ≠ en {expected}")
        if key in ru and SPEC.findall(ru[key]) != expected:
            problems.append(f"{label}: {key} [ru] плейсхолдеры {SPEC.findall(ru[key])} ≠ en {expected}")
    return problems


main = tr_table(ROOT / "Localization.swift")
shell = tr_table(ROOT / "Localization+shell.swift")
problems = check("Vaqlo", main, plain_table(ROOT / "Localization+ru.swift", "ru"))
problems += check("Оболочка", shell, plain_table(ROOT / "Localization+shell.swift", "shellRu"))
tables = {"основная": main, "оболочка": shell}
names = list(tables)
for i, a in enumerate(names):
    for b in names[i + 1:]:
        for key in tables[a].keys() & tables[b].keys():
            problems.append(f"ключ {key} есть в двух таблицах: {a} и {b}")

for p in sorted(problems):
    print(p)
print(f"ключей: Vaqlo {len(main)}, оболочка {len(shell)}; проблем: {len(problems)}")
sys.exit(1 if problems else 0)
