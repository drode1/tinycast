<h1 align="center">
  <img src="docs/images/icon.png" alt="Иконка Tinycast" width="128" height="128"><br>
  Tinycast (форк drode1)
</h1>

<p align="center">
  Форк <a href="https://github.com/abue-ammar/tinycast">abue-ammar/tinycast</a>, нативного лаунчера для macOS,<br>
  с Vim-навигацией, точными сочетаниями клавиш и сохранёнными расширениями Raycast.
</p>

<p align="center">
  <a href="README.md">English</a> · <strong>Русский</strong>
</p>

<p align="center">
  <a href="https://github.com/drode1/tinycast/releases/latest"><img alt="Последний релиз" src="https://img.shields.io/github/v/release/drode1/tinycast?sort=semver&amp;display_name=tag&amp;label=release"></a>
  <a href="https://github.com/drode1/tinycast/actions/workflows/fork-release.yml"><img alt="Release build" src="https://img.shields.io/github/actions/workflow/status/drode1/tinycast/fork-release.yml?branch=main&amp;label=build"></a>
  <img alt="macOS 26 и новее" src="https://img.shields.io/badge/macOS-26%2B-black?logo=apple">
  <a href="LICENSE"><img alt="Лицензия AGPL-3.0" src="https://img.shields.io/badge/license-AGPL--3.0-blue"></a>
</p>

<p align="center">
  <img src="docs/screenshot.jpg" alt="Палитра команд Tinycast">
</p>

## О форке

Это **drode1/tinycast**, личный форк [Tinycast](https://github.com/abue-ammar/tinycast) от
Md Abue Ammar. Tinycast — быстрый нативный лаунчер на SwiftUI и AppKit: без зависимостей, без
Electron, без телеметрии. Всё, что не перечислено ниже, работает как в upstream-релизе 0.22.0;
описание возможностей есть в [документации upstream](https://tinycast.dev/docs/).

## Что добавлено

- **Vim-навигация.** Settings → General → Navigation Bindings → **Vim**: ⌃J/⌃K двигают вниз и
  вверх, ⌃H/⌃L влево и вправо во всех списках, сетках и меню. Emacs-сочетания ⌃N/⌃P/⌃F/⌃B
  продолжают работать, а в редакторах расширений и текстовых формах ⌃H/⌃J/⌃K/⌃L остаются за
  полем ввода. Настройка попадает в файл настроек (`general.navigationBindings`), бэкапы и
  синхронизацию.
- **Расширения Raycast остаются.** После 0.22.0 upstream заменил рантайм Raycast своим нативным
  хостом расширений ([#2143](https://github.com/abue-ammar/tinycast/pull/2143),
  [#2144](https://github.com/abue-ammar/tinycast/pull/2144)). В форке рантайм на JavaScriptCore
  сохранён, поэтому расширения из Raycast Store и репозитория `raycast/extensions` по-прежнему
  ставятся и работают.
- **Мини-календарь.** Команда **Mini Calendar**: месяц с точками событий, рядом события и
  напоминания дня и форма для новых, всё внутри палитры. Ей можно назначить глобальную клавишу, а
  Settings → Calendar → **Mini Calendar** добавляет необязательный значок в строке меню.
  Подробности: [docs/features/mini-calendar.md](docs/features/mini-calendar.md).
- **Установка через Homebrew** из собственного тапа форка; сборку делает workflow **Fork release**.

## Что исправлено

- **⌘K и ⌘P срабатывают только на чистый ⌘.** Раньше Actions (⌘K) и фильтр (⌘P) палитры
  перехватывали и ⌘⌥K, ⌘⌥P, ⌘⇧P и похожие сочетания. Теперь они доходят до расширения, и ⌘⌥P
  в Bitwarden (Paste Password) вставляет пароль, а не открывает выбор папки
  ([обсуждение #1970 в upstream](https://github.com/abue-ammar/tinycast/discussions/1970)).
- **Нет плашки «Raycast extensions will be removed»** в лаунчере, потому что расширения остаются.
- **Снова вставляются пароли.** Вставка из менеджера паролей доходит до поля пароля: upstream
  [#2117](https://github.com/abue-ammar/tinycast/pull/2117) запрещал ⌘V, когда фокус в поле пароля.
- **About показывает форк:** его репозиторий, автора форка и оригинальный проект, без сайта,
  Discord, X и кнопки Support из upstream. Пунктов Support в меню и окна-напоминания тоже нет, а
  Changelog открывает релизы этого форка.

## Установка

Нужен Mac на Apple silicon с macOS 26 или новее. Сначала удали официальный cask, потому что оба
ставят `Tinycast.app`:

```sh
brew uninstall --cask tinycast tinycast@beta 2>/dev/null
brew tap drode1/tinycast https://github.com/drode1/tinycast
brew install --cask drode1/tinycast/tinycast
```

Официальный cask тоже называется `tinycast`, поэтому всегда указывай полное имя
`drode1/tinycast/tinycast`. Обновление: `brew upgrade --cask drode1/tinycast/tinycast`.
Настройки, расширения и история переносятся из официальной сборки, потому что bundle id тот же.

Что важно знать:

- Сборка подписана собственным самоподписанным сертификатом форка, без Developer ID и без
  нотаризации. Cask снимает флаг карантина; DMG, скачанный вручную, в первый раз открывается через
  правый клик → «Открыть». Сертификат не меняется, поэтому macOS сохраняет доступ Accessibility
  между обновлениями. После перехода с ad hoc сборки (0.22.3 и раньше) выдай доступ ещё раз:
  удали Tinycast из списка в Системных настройках и добавь заново.
- Синхронизация через iCloud недоступна.
- Check for Updates смотрит релизы этого форка. Кнопка **Update** копирует команду
  `brew upgrade --cask drode1/tinycast/tinycast`, её нужно выполнить в Терминале.
- Не ставь и не открывай на том же Mac официальный Tinycast новее 0.22.0. У него тот же
  bundle id, и при первом запуске он предложит удалить расширения Raycast или заменить форк.

## Выпуск релиза

Один раз на своём Mac: `./Scripts/fork-create-signing-identity.sh` создаёт сертификат подписи форка,
сохраняет копию в связке ключей входа и кладёт его в секреты Actions `FORK_SIGNING_P12_BASE64` и
`FORK_SIGNING_P12_PASSWORD`. Без них workflow подписывает сборку ad hoc.

Actions → **Fork release** → Run workflow с новой версией, например `0.22.1`. Workflow гоняет
тесты форка, собирает и упаковывает `Tinycast-<версия>.dmg`, публикует релиз `v<версия>` и
обновляет `Casks/tinycast.rb`. Каждому релизу нужен новый номер версии. Параметр `runner`
позволяет собрать на своём Mac, зарегистрированном как self-hosted раннер, если macOS-раннеры
GitHub заняты.

Собственные workflow upstream (релиз, сайт, зеркало, триаж) удалены: им нужны секреты подписи и
хостинга upstream.

## Upstream

Tinycast делает [Md Abue Ammar](https://github.com/abue-ammar). Форк не вливает upstream main
после 0.22.0, полезные исправления переносятся вручную. Поддержать оригинальный проект можно на
[tinycast.dev/support](https://tinycast.dev/support).

## Лицензия

[AGPL-3.0](LICENSE), как и у upstream.
