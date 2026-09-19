# Токены дизайнера — справочник

`tokens.json` — файл дизайнера из пакета AG-0005 без правок: так его можно сверять с новой версией
от дизайнера побайтно.

**Источник истины значений — Dart в `modules/ui_kit/lib/theme`** (D40), а не этот файл.
Генератора нет. Где json расходится с кодом, прав код, а расхождение уходит дизайнеру (⏳ Q24).
Правило, по которому код собран:

- **примитивы** — цвет, типографика, форма (`color.*`, `typography`, `shape`) — из кита Olamiz 1:1;
- **семантика и каркас** — тоны статусов (`semantic.statusColor`) и `layout` — из этого файла.

## Как читать

| Раздел json | В коде |
|---|---|
| `color.light` / `color.dark` | `AlgColors.light` / `AlgColors.dark`, `context.alg` |
| `color.*.tint*` / `border*` | не поля, а `tintOf` / `tintHiOf` / `borderOf` поверх роли |
| `color.tintScale` | поля `tint`, `tintHi`, `tintBorder`, `neutralTint`, `neutralTintHi`, `neutralBorder` |
| `typography.styles` | `AlgTypography` |
| `shape` | `AlgShapes` (+ `radiusBadge`) |
| `motion` | константы внутри компонентов (`Toast.displayDuration`, `AppButton.fillRunDuration`…) |
| `layout` | `AlgLayout`; `device.safeTop/safeBottom` и нижние 42 у панели — рамка макета, в коде — `viewPadding` |
| `semantic.statusColor` | `AlgStatusTone.paletteOf` |
| `semantic.docStatus` / `caseStatus` | не в ките — словарь фич, ⏳ Q23 |
| `semantic.icons` | `AlgIcons` |

## Шкала альф

Тинты — не отдельные цвета, а прозрачность поверх базового цвета роли. Своих альф не вводить.

| Шкала | Светлая | Тёмная |
|---|---|---|
| Цветные роли (`primary`, `success`, `error`, `tertiary`) | `.08 / .14 / .22` | `.16 / .22 / .34` |
| Нейтральная (чёрный в светлой, белый в тёмной) | `.035 / .06 / .12` | `.05 / .09 / .16` |
