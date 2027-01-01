# Mac Awake ⚡

[English ↓](#english)

**Mac Awake** — маленькое нативное приложение для строки меню macOS. Оно помогает продолжать вайбкодинг, локальные сборки, задачи Codex и ChatGPT, когда ты отошёл от компьютера. Можно удерживать Mac активным от сети и аккумулятора, в том числе с закрытой крышкой.

**0.2.1 · macOS 13+ · Apple Silicon (ARM64).** Сборка из исходников также возможна на Intel.

## Возможности

- Белая молния с зелёной точкой — защита активна; полупрозрачный полумесяц с красной точкой — выключена.
- Один переключатель в компактном меню; настройки через троеточие, справка через «?».
- Источник питания: только сеть либо сеть и аккумулятор. При отключении сети в режиме «Только от сети» сессия завершается.
- Режим открытой или закрытой крышки. Экран может гаснуть и блокироваться независимо от удержания системы.
- Таймер на 1, 3, 5, 12, 24 часа или своё время в минутах. После истечения отключается защита и приложение запрашивает системный сон.
- Русский и английский языки, настройки запоминаются.
- Защита аккумулятора: от батареи сессия останавливается при заряде 15% или ниже.

## Установка и запуск

1. Распакуй архив `Mac-Awake-0.2.1-arm64.zip` (если получена готовая сборка) или собери приложение по инструкции ниже.
2. Перетащи `Mac Awake.app` в Finder → Программы (Applications). Если уже установлена старая версия, сначала выйди из неё, затем замени приложение. Для поиска через Spotlight нажми ⌘ + Пробел и введи Mac Awake.
3. Открой приложение двойным щелчком — в строке меню появится иконка. Сборка подписана локальной ad-hoc подписью, не нотарифицирована Apple; если macOS блокирует запуск, используй только файл, происхождению которого доверяешь, и штатное разрешение запуска в настройках macOS.
4. В меню выбери троеточие → источник питания и режим крышки, затем нажми «Включить».
5. Для режима закрытой крышки подтверди запрос администратора macOS. Пароль вводится в системном окне и не сохраняется приложением. Режим подтверждается только после проверки `SleepDisabled`. Запрос теперь исполняется в отслеживаемом процессе; при ошибке приложение показывает системную диагностику.
6. Чтобы отключить защиту, нажми «Выключить». Для выхода открой троеточие → «Выйти из Mac Awake».

### Ярлык, Dock и рабочий стол

- Чтобы закрепить приложение в Dock, перетащи `Mac Awake.app` из папки «Программы» в область приложений Dock.
- Для ярлыка на рабочем столе выдели приложение в Finder, выбери «Файл → Создать псевдоним» (⌘L), перемести псевдоним на Рабочий стол. Само приложение оставь в «Программах». В локальной папке dist также подготовлен псевдоним Mac Awake (Shortcut).alias; после перемещения утилиты можно создать новый.
- Повторный запуск через Finder или Spotlight открывает меню уже работающего приложения.

### Как это работает

Обычный режим использует временный системный запрос IOKit. Режим закрытой крышки использует проверенный вручную на Mac автора системный параметр `pmset -a disablesleep 1` и ограниченный привилегированный сторож. Сторож отслеживает активность приложения, таймер, источник питания и батарею; при завершении восстанавливает `SleepDisabled 0`. Приложение не устанавливает постоянных служб, не меняет sudoers и ничего не отправляет в сеть.

**Важно:** не оставляй работающий ноутбук в закрытом рюкзаке или сумке: обеспечь вентиляцию. Закрытая крышка требует разрешения администратора и зависит от версии macOS. Утилита не отключает защиту от перегрева и критического разряда и не гарантирует сохранение сети или работоспособность конкретного сервиса. Блокировка экрана не означает сон. Если после аварийного завершения или перезагрузки сон не восстановился, проверь `pmset -g` и, если параметр был включён именно Mac Awake, выполни `sudo pmset -a disablesleep 0`.

## Сборка из исходников

Требуются macOS 13+ и Apple Command Line Tools (`xcode-select --install`).
```sh
./scripts/build.sh
open "dist/Mac Awake.app"
"dist/Mac Awake.app/Contents/MacOS/MacAwake" --self-test
python3 scripts/test-watchdog.py
```
Скрипт теста сторожа использует имитацию pmset и не меняет параметры питания.

---

## English

**Mac Awake** is a lightweight, native macOS menu bar utility for vibe coding and unattended local projects. It keeps your Mac active while builds, Codex, or ChatGPT tasks run, including on battery and optionally with the lid closed.

**0.2.1 · macOS 13+ · Apple Silicon (ARM64).** Source builds also support Intel.

### Features

- White lightning with a green dot when active; a translucent crescent with a red dot when off.
- One toggle in a compact popover, settings under the ellipsis, and help under the question mark.
- Run on AC only or on both AC and battery. Disconnecting AC in AC-only mode stops the session.
- Open-lid or closed-lid mode; display sleep and screen locking are independent.
- Sleep timer: 1, 3, 5, 12 or 24 hours, or custom minutes. Expiration turns protection off and requests system sleep.
- Russian and English interfaces; preferences persist.
- On battery, protection stops at 15% charge or below.

### Installation and use

1. Extract `Mac-Awake-0.2.1-arm64.zip` if you have a prebuilt package, or build from source.
2. Drag `Mac Awake.app` into Finder → Applications. Quit the older version first, then replace it. Use Command + Space and search for Mac Awake in Spotlight.
3. Double-click the app. Its icon appears in the menu bar. The local build is ad-hoc signed, not notarized by Apple; only allow the app through normal macOS controls if you trust its origin.
4. Open the ellipsis settings, select the power and lid modes, then click **Turn on**.
5. Closed-lid mode requires confirmation in the macOS administrator dialog. The app does not store your password. Activation is confirmed only after checking the system's `SleepDisabled` flag. The tracked authorization process exposes the system error if activation fails.
6. Click **Turn off** to restore normal sleep; use the ellipsis menu to quit.

### Desktop shortcut, Dock and search

- Drag the app from Applications into the application area of the Dock to pin it.
- To create a desktop shortcut, select the app in Finder, choose File → Make Alias (Command + L), and move the alias to the Desktop. Leave the app itself in Applications. A local Mac Awake (Shortcut).alias is also prepared in dist; create a new one after moving the app if needed.
- Reopening an already-running app opens its popover.

### How it works

Open-lid mode acquires a temporary IOKit assertion. Closed-lid mode uses `pmset -a disablesleep 1`, manually confirmed on the author's Mac, with a restricted privileged watchdog. The watchdog monitors the app, timer, power source and battery, restoring `SleepDisabled 0` when the session ends. No permanent background service, sudoers changes, or network data collection.

**Important:** never leave a running laptop in a sealed backpack or bag; provide ventilation. Closed-lid behavior depends on macOS and requires admin authorization. The app does not disable thermal protection or critical-battery shutdown, and cannot guarantee connectivity or third-party process availability. Screen locking is not system sleep. If sleep was not restored after an exceptional crash or reboot, check `pmset -g`; only if Mac Awake enabled the flag, run `sudo pmset -a disablesleep 0`.

### Build from source

Install Apple Command Line Tools (`xcode-select --install`) on macOS 13+.
```sh
./scripts/build.sh
open "dist/Mac Awake.app"
"dist/Mac Awake.app/Contents/MacOS/MacAwake" --self-test
python3 scripts/test-watchdog.py
```
The watchdog test uses a simulated pmset and does not modify real power settings.

[GitHub doublden](https://github.com/doublden) · © 2027 doublden

[CHANGELOG / Журнал версий](CHANGELOG.md) · [STATUS](STATUS.md) · [SPEC](SPEC.md)
