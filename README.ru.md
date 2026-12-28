# Omarchy Lock Designs

[🇬🇧 English](README.md)

22 дизайна экрана блокировки [Omarchy](https://omarchy.org). Аутентификация не тронута: пароль, PAM и
отпечаток — стоковый сервис `omarchy.lock`, заменён только вид.

![Дизайны](screenshots/designs.webp)

<!-- Demo video: repo-videos/omarchy-lock-designs.mp4 — drag it here when editing this file on GitHub -->

classic (сток), zen, dock, island, split, sheet, card, cinema, poster, editorial, analog, flip, ring,
calendar, terminal, neon, system, music, aurora, rain, constellation, dotmatrix, glyph, liquid. Цвета и шрифт — из текущей темы
(`dotmatrix` использует фирменную чёрную рамку `#000000`, матричные часы `Doto` Bold, подписи `Space Mono`,
круглые LED-точки пароля и красный `#d71921` только при ошибке входа). `glyph` — экран блокировки
[glyph-rice](https://github.com/Nebelung-cloud/glyph-rice) (GPL-3.0): часы Doto на всю ширину, обои собираются из точек
в виде из `~/.config/omarchy/wallpaper-look.json`, аватар в кольце светодиодов, пилюля пароля из точек с красной кареткой,
волна по точкам, пока PAM проверяет, и тряска при неверном пароле. `liquid` — по мотивам экрана блокировки
[Vitreus](https://github.com/natepayn3/Vitreus): обои расплываются (`liquidBlur`, 0–1), светящиеся часы, стеклянные аватар
и пилюля пароля, каждый символ — случайная фигура из 16 (их `shapes.svg`, MIT; `"liquidShapes": "dots"` — просто точки),
красная вспышка и тряска при ошибке.

## Установка

```sh
omarchy plugin add https://github.com/KamradSmeshnyavy/omarchy-lock-designs --enable
omarchy restart shell
echo '{"design": "flip"}' > ~/.config/omarchy/lock-design.json
```

Посмотреть дизайн без блокировки (Esc или клик — закрыть):

```sh
omarchy-shell lock previewDesign flip
```

Вернуть стоковый экран: `omarchy plugin enable omarchy.lock`.


## Требования

Omarchy 4 (Quattro) с его оболочкой. Проверено на Omarchy 4.0.6 и Quickshell 0.3.2.

- Аутентификация — стоковый PAM Omarchy, ставить ничего не нужно.
- Дизайны DOT-MATRIX используют шрифты из [Customizer](https://github.com/KamradSmeshnyavy/omarchy-customizer) (Doto, Space Grotesk, Space Mono); без них — шрифт Omarchy.

## Удаление

```sh
omarchy plugin enable omarchy.lock      # сначала вернуть стоковый
omarchy plugin remove kamradsmeshnyavy.lock
omarchy restart shell
```

Настройки остаются в `~/.config/omarchy/lock-design.json` — удалите их вручную, если не нужны.

## Безопасность

- `Service.qml` — стоковый, логика аутентификации не менялась. Правки помечены `// design:`: `LockView`
  заменён на `LockHost` в двух местах, добавлены IPC `previewDesign` и закрытие превью по Esc.
- Дизайн видит только то же, что стоковый `LockView`: состояние и введённый текст, который он отдаёт
  сигналом `submitPassword`.
- `LockHost` показывает стоковый `LockView`, если дизайн не загрузился, не найден или за 0,5 с не назначил
  поле пароля. Экран без ввода пароля не остаётся.
- Клон наследует капабилити `authentication` от `omarchy.lock`: шелл изолирует его так же.
- Если что-то сломалось на заблокированном экране: TTY (Ctrl+Alt+F3) →
  `omarchy plugin enable omarchy.lock` или `loginctl unlock-session`.

## Настройки — `~/.config/omarchy/lock-design.json`

Файл читается на лету.

| Ключ | Умолч. | |
|---|---|---|
| `design` | `classic` | id дизайна |
| `clock24` | `true` | 24-часовой формат |
| `showSeconds` | `false` | секунды |
| `showDate` | `true` | дата |
| `wallpaperBlur` | `1` | размытие обоев 0–1 |
| `wallpaperDim` | `0` | затемнение обоев 0–0.9 |
| `reduceMotion` | `false` | без анимаций (aurora, rain, секундная стрелка) |
| `ownerMessage` | `Привет, $USER` | приветствие (по-английски — `Hello, $USER`) |
| `lang` | — | `en` / `ru`; иначе `lang` из `~/.config/omarchy/customizer.json`, затем `$LANG` |
| `avatar` | `~/.face` | картинка аватара; нет — первая буква имени |

## Свой дизайн

`~/.config/omarchy/lock-designs/Mine.qml`, выбирается как `my:Mine.qml`:

```qml
import QtQuick
import "../plugins/kamradsmeshnyavy.lock/designs"

DesignBase {
  id: root
  field: pw                       // обязательно: иначе покажется стоковый экран
  Wallpaper { anchors.fill: parent; host: root }
  Text { text: root.time; color: root.fg; font.family: root.font; font.pixelSize: 80 }
  PasswordField { id: pw; host: root; anchors.centerIn: parent }
}
```

В `DesignBase` есть `time`, `hours`, `minutes`, `dateText`, `now`, `greeting`, `userName`, `lang`, `tr()`, цвета
`bg fg accent muted`, `font`, `withAlpha()`, `opt(key, def)` и флаг `preview`. Проверка:
`omarchy-shell lock previewDesign my:Mine.qml`.

## SDDM-темы (qylock)

Экраном блокировки может быть любая SDDM-тема на QML: дизайн `sddm:<тема>` загружает `designs/SddmHost.qml`, а он даёт
теме то же, что SDDM, — `sddm` (вход, питание, `loginFailed` / `loginSucceeded`), `config` (из `theme.conf`, с
`stringValue` / `boolValue` / `intValue`), `userModel`, `sessionModel`, `keyboard`. `sddm.login()` только передаёт пароль в
стоковый PAM этого плагина; неверный пароль — тема играет свой `loginFailed`. Тема не загрузилась — показан стоковый вид;
**Ctrl+Alt+Enter** на экране блокировки бросает тему со сломанным вводом и показывает стоковое поле пароля.

Темы [qylock](https://github.com/Darkkal44/qylock) (GPL-3.0; арт из игр и видеофоны) в этот репозиторий не входят:
`omarchy-lock-themes` (в dotfiles, `scripts/bin`) скачивает их в `~/.local/share/omarchy-lock-themes` (sparse-клон) и
переписывает импорты Qt5 на шимы самого qylock. `list [--remote]`, `fetch <тема>… | --all`, `set <тема>`,
`preview <тема>`, `update`; `sddm <тема>` ставит ту же тему на экран входа SDDM (sudo, оригинальные файлы — у SDDM свои
`SddmComponents`, а домашний каталог ему не виден), `sddm-test <тема>` показывает её в настоящем greeter'е в окне,
`sddm reset` возвращает вход Omarchy. В Customizer: **Lock** → SDDM-темы (скачать одну или все, превью, выбор).

## Файлы

| Файл | |
|---|---|
| `LockHost.qml` | загрузчик дизайна с фолбэком |
| `designs/designs.json` | реестр: `id`, `file`, `name`, `description`, `tags` |
| `designs/*.qml` | дизайны и общие части: `DesignBase`, `PasswordField`, `Wallpaper`, `Avatar` |

Обновление Omarchy: `diff -u $OMARCHY_PATH/shell/plugins/lock/Service.qml Service.qml` — перенести блоки
`// design:`.

В [моих dotfiles](https://github.com/KamradSmeshnyavy/dotfiles) дизайн и настройки выбираются в оверлее
Customizer, превью рендерятся в цветах текущей темы.

## Вместе с Customizer

[omarchy-customizer](https://github.com/KamradSmeshnyavy/omarchy-customizer) — один оверлей (Super+Shift+T) с живым предпросмотром для настроек этого
плагина и всего остального оформления: темы, обои, анимации Hyprland, прозрачность, блюр, шейдеры экрана.
Поставьте его рядом с этим плагином (остальные компаньоны он найдёт сам):

```sh
omarchy plugin add https://github.com/KamradSmeshnyavy/omarchy-customizer --enable
```

## Дизайны стилей

`style-flat`, `style-glass`, `style-fluent`, `style-paper`, `style-neumorph`, `style-brutal`, `style-retro`, `style-neon` —
раскладка DOT-MATRIX (крупные часы, дата, поле пароля с точками, подсказка отпечатка, девиз) в отделке стиля Customizer:
один `designs/StyleLock.qml` с `look` и маленькие обёртки `designs/Style<Look>.qml`. Цвета — из темы.

## Лицензия

GPL-3.0 (см. [LICENSE](LICENSE); прежние версии — MIT), авторы заимствований — в [NOTICE](NOTICE). Основано на
`omarchy.lock` из [Omarchy](https://github.com/basecamp/omarchy) (MIT, © David Heinemeier Hansson); дизайн `glyph` — из
[glyph-rice](https://github.com/Nebelung-cloud/glyph-rice) (GPL-3.0). Идея —
[omarchy-lock-explorer](https://github.com/SirJul1337/omarchy-lock-explorer), код оттуда не используется.

- **yami** — по мотивам экрана входа yami ([Trendorin/yami](https://github.com/Trendorin/yami), MIT, код свой): крупные пиксельные часы Tiny5 с жёсткой тенью, дата, строка «замок · пользователь», поле пароля в рамке в пиксель с блочным курсором, sleep / reboot / power off, хост и раскладка в ячейках.
- **Cozytile** — по мотивам SDDM-тем [Cozytile](https://github.com/Darkkal44/Cozytile) (без лицензии, только облик, код свой): обои под чёрной вуалью 75 % с падающими и кружащимися лепестками; слева — крупное время Orbitron, дата капителью с разрядкой цветом акцента, имя пользователя, полупрозрачное поле пароля с рамкой акцентом и кнопка CONFIRM.
- **Unit-3** — по мотивам экрана блокировки NieR из [Unit-3](https://github.com/samyns/Unit-3) (MIT, `designs/Unit3.qml`): обои под бежевой вуалью с сеткой (его кадр пиксельной волны из видео в репозитории нет), служебные строки по углам и бегущая строка SYSTEM SCAN, по центру бежевый лист, въезжающий сверху из-под шторки, ромб NR / 2B, имя, часы, поле пароля «▸» с шестью квадратиками и кнопка Login, заливающаяся чернилами; при неверном пароле лист трясётся.
- **surface** — по мотивам hyprlock «stellarium» из [surface-dots](https://github.com/snes19xx/surface-dots) (snes19xx, README разрешает брать со ссылкой; код свой): притемнённые обои, огромные часы EB Garamond с минутами зелёным курсивом и двумя точками вместо двоеточия, дата курсивом, «Welcome back, имя.», тёмное поле пароля с ENTER PASSPHRASE TO UNLOCK, заряд справа сверху и фаза Луны с освещённостью слева снизу (считается локально — без погоды, экран блокировки не ходит в сеть).
- **Caelestia** — экран блокировки [caelestia-dots/shell](https://github.com/caelestia-dots/shell) в переносе [omacale](https://github.com/AyushKr2003/omacale) (GPL-3.0), на его же коде из `omarchy-rices/caelestia` (`designs/Caelestia.qml` — только мост): квадрат с замком с поворотом раскрывается в карточку с погодой, сведениями о системе, плеером, высокими часами, паролем фигурами Material, ресурсами и уведомлениями (скрыты до входа), а после входа складывается обратно. Переключатели — в окне настроек самого райса, страница «Блокировка». Если кода райса нет, показывается простое поле пароля.
- **Nodes** — по [видео u/Sturdy_Individual](https://www.reddit.com/r/unixporn/comments/1yu19jk/) (конфиги не выложены, код свой, `designs/Nodes.qml`): экран в сетку, плашка с часами на линии от края до края — её белая часть показывает заряд, — над ней трек со столбиками звука. Начали печатать — часы сменяет поле пароля, квадрат на символ; без ввода часы возвращаются через `ndLockBack` секунд (8). Наклон плашек за курсором — `ndLockTilt` (8°, 0 — ровно). После входа линии сматываются за 0,34 с: дизайн может назвать `exitMs` и `exitColor`, и служба доиграет его выход (не дольше 0,7 с), прежде чем отпустить экран.
- **Rumda** — по мотивам экрана блокировки Rumda ([hexonide/rumda](https://github.com/hexonide/rumda), только облик, код свой): притемнённые обои, крупное жирное время тёплым акцентом, дата моноширинным шрифтом, маленькое скруглённое поле пароля с курсивным «...password...».
- **Retro CRT** — по мотивам экрана блокировки стиля Retro из [elifouts/Dotfiles](https://github.com/elifouts/Dotfiles) (GPL-3.0, только облик, `designs/Crt.qml`): чёрный экран трубки, HELLO, USER в углу, крупные часы Terminess цветом трубки с мелкими секундами, дата, квадрат с замком, раскрывающийся в поле пароля, квадраты сна / перезагрузки / выключения и карточка NOW PLAYING; включается как трубка.

- **Modern** — по мотивам экрана блокировки стиля Modern из [elifouts/Dotfiles](https://github.com/elifouts/Dotfiles) (GPL-3.0, только облик, `designs/Modern.qml`): обои под сильным размытием, «Hello имя» курсивом с именем акцентом, тёмная скруглённая пилюля пароля, раскрывающаяся при наборе; при неверном пароле трясётся.
