# Шрифты sra4

Дизайн-система sra4 (стиль H «Терминал»): IBM Plex Sans — текст, IBM Plex Mono — числа, Pixelify Sans — только логотип.

| Файл | Шрифт | Лицензия |
|---|---|---|
| `IBMPlexSans-VF.ttf` | IBM Plex Sans, переменный (`wdth`, `wght`) | `IBMPlexSans-OFL.txt` |
| `IBMPlexMono-Regular.ttf`, `-Medium`, `-SemiBold` | IBM Plex Mono | `IBMPlexMono-OFL.txt` |
| `PixelifySans-VF.ttf` | Pixelify Sans, переменный (`wght`) | `PixelifySans-OFL.txt` |

- Источник — репозиторий Google Fonts, `github.com/google/fonts`, папки `ofl/ibmplexsans`, `ofl/ibmplexmono`, `ofl/pixelifysans`, коммит `fbe8181` (2026-11-05). Переменные файлы там называются `IBMPlexSans[wdth,wght].ttf` и `PixelifySans[wght].ttf`; переименованы без изменений, чтобы скобки не мешали шаблонам оболочки.
- Все три — SIL Open Font License 1.1: можно встраивать и распространять вместе с приложением, текст лицензии лежит рядом и попадает в бандл.
- Приложение регистрирует шрифты при запуске (`BundledFonts.register()`), обращается к начертаниям по PostScript-именам: `IBMPlexSans-SemiBold`, `IBMPlexMono-Regular`, `PixelifySans-SemiBold`.
