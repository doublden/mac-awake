# Mac Awake

[English](#english) · [Скачать для Mac с чипом Apple](https://github.com/doublden/mac-awake/raw/v1.0.1/downloads/Mac-Awake-1.0.1-arm64.zip)

**Mac Awake не даёт Mac уснуть, пока ты отошёл.** Можно оставить ИИ-помощника заканчивать задачу, запустить сборку проекта или поставить на скачивание большой файл. По умолчанию приложение предотвращает автоматический сон компьютера и выключение экрана при бездействии.

Приложение живёт в строке меню рядом с часами. Работает от сети и от аккумулятора. На MacBook можно отдельно разрешить работу с закрытой крышкой.

## Как установить

1. [Скачай Mac Awake 1.0.1](https://github.com/doublden/mac-awake/raw/v1.0.1/downloads/Mac-Awake-1.0.1-arm64.zip). Готовая сборка подходит для Mac с чипом Apple и macOS 13 или новее. Проверить свой Mac можно в меню  → «Об этом Mac».
2. Дважды нажми на ZIP-файл. Перетащи **Mac Awake.app** в папку **Программы**.
3. Открой Mac Awake из «Программ». Рядом с часами появится полумесяц с красной точкой. Основное окно открывается по нажатию на этот значок.

Сборка подписана локально и не прошла нотариальную проверку Apple. Если macOS блокирует первый запуск, сверь источник загрузки и прочитай [инструкцию Apple](https://support.apple.com/ru-ru/102445).

## Как оставить Mac работать

Нажми на полумесяц и выбери **«Включить»**. Появится молния с зелёной точкой. Теперь можно отойти. Mac и дисплей защищены от автоматического сна.

- **Левый клик** открывает окно с таймером, справкой и настройками.
- **Правый клик** или **Control + клик** открывает быстрое меню. На трекпаде можно нажать двумя пальцами, если этот жест включён.
- **«Выключить»** возвращает обычный режим сна. Значок остаётся рядом с часами.
- **«Выйти из Mac Awake»** также закрывает приложение. Чтобы открыть его снова, нажми ⌘ + Пробел и введи Mac Awake.

### Экран и блокировка

В **«…» → «Экран»** по умолчанию включено **«Не выключать экран»**. Пока Mac Awake активен, macOS получает отдельные запросы на предотвращение сна системы и дисплея. Если хочется экономить заряд, отключи эту галочку и снова нажми «Включить». Mac продолжит выполнять задачи, даже если дисплей погаснет.

Пароль после выключения дисплея, запуск заставки и ручная блокировка управляются самой macOS. В **Системных настройках → Экран блокировки** можно настроить интервал запроса пароля. [Инструкция Apple](https://support.apple.com/ru-ru/guide/mac-help/mchlp2270/mac). Mac Awake не меняет пароль и настройки безопасности. При закрытии крышки встроенный экран выключается.

### Если хочешь закрыть крышку

Открой **«…» → «Крышка MacBook» → «Открытая и закрытая»**. Нажми **«Включить»**, подтверди системный запрос администратора и дождись зелёной точки. Только после этого закрывай крышку. Разрешение нужно для временного изменения системной настройки сна. Пароль получает macOS.

По результатам пользовательской проверки 02.01.2027 Mac с закрытой крышкой проработал пять часов и не уснул после завершения задачи ИИ.

Первый раз проверь режим на короткой задаче. Его работа зависит от модели Mac и версии macOS. **Оставляй работающий MacBook на твёрдой поверхности с доступом воздуха. Перед тем как убрать его в сумку или рюкзак, выключи Mac Awake и дай ноутбуку уснуть.**

### Если нужно уйти на пару часов

Нажми на таймер. Выбери 1, 3, 5, 12 или 24 часа либо укажи время в минутах. Например, для двух часов введи **120** и нажми **«Готово»**. Если видишь полумесяц, нажми **«Включить»**. Если уже горит молния, отсчёт начнётся сразу.

Когда время закончится, Mac Awake попросит macOS перевести компьютер в сон, даже если задача ещё выполняется. Приложение не отслеживает завершение задач. Выбери **«Без таймера»**, чтобы отменить отсчёт.

### Если работаешь без зарядки

В **«…» → «Источник питания»** выбери **«От сети и батареи»**. При заряде 15% или ниже Mac Awake перестанет удерживать Mac от сна. В режиме **«Только от сети»** это произойдёт сразу после отключения зарядки. После смены режима питания, крышки или экрана нажми **«Включить»** заново.

### Как добавить значок в Dock или на рабочий стол

- **Dock** — перетащи Mac Awake из «Программ» в Dock рядом с другими приложениями.
- **Рабочий стол** — выдели Mac Awake в «Программах», нажми ⌘ + L и перетащи созданный псевдоним на рабочий стол. Само приложение оставь в «Программах».

<a id="recovery-ru"></a>
### Если Mac не засыпает после выхода

Подожди несколько секунд. Если режим закрытой крышки завершился аварийно, открой Терминал и выполни `pmset -g`. Только если видишь `SleepDisabled 1` и знаешь, что этот режим включил именно Mac Awake, верни обычный сон командой `sudo pmset -a disablesleep 0`.

Mac Awake работает локально, не собирает аналитику и не подключается к ИИ-сервисам. Он предотвращает автоматический сон компьютера. Для онлайн-задач по-прежнему нужны интернет и активный сеанс в самом сервисе.

---

## English

[Download Mac Awake 1.0.1 for Apple silicon](https://github.com/doublden/mac-awake/raw/v1.0.1/downloads/Mac-Awake-1.0.1-arm64.zip) · [Русский](#mac-awake)

**Mac Awake keeps your Mac awake while you step away.** Let an AI assistant finish a task, build a project or download a large file. By default, the app prevents idle sleep of both the Mac and the display.

Mac Awake lives in the menu bar near the clock. It works on battery or AC power, with an optional closed-lid mode for MacBooks.

### Install and start

1. Download the ZIP above. The app requires an Apple silicon Mac running macOS 13 or later. Check your model under  → About This Mac.
2. Double-click the ZIP and drag **Mac Awake.app** to **Applications**.
3. Open Mac Awake from Applications. Look for a crescent with a red dot near the clock. Click it to open the controls. To switch from Russian to English, click **… → Язык → English**.

This build is signed locally and has not been notarized by Apple. If macOS blocks it, verify where you downloaded it and follow [Apple’s guide](https://support.apple.com/en-us/102445).

### Keep your Mac awake

Click the crescent, then **Turn on**. A lightning bolt with a green dot means idle sleep protection is active.

- **Click** the icon for the timer, help and settings.
- **Right-click** or **Control-click** for quick controls. On a trackpad, you can also use a two-finger click if enabled.
- **Turn off** restores normal sleep and leaves the icon in the menu bar.
- **Quit Mac Awake** also closes the app. Press ⌘ + Space and type Mac Awake to open it again.

### Display and screen locking

**… → Display → Keep display awake** is enabled by default. While Mac Awake is active, it requests separate system and display idle-sleep protection. To save battery, uncheck this option and click Turn on again. Your Mac keeps working even if the display turns off.

The password prompt, screen saver and manual screen lock are controlled by macOS. You can adjust the password delay in **System Settings → Lock Screen**. [Apple’s guide](https://support.apple.com/en-us/guide/mac-help/mchlp2270/mac). Mac Awake leaves your password and security settings unchanged. Closing the lid turns off the built-in display.

### Close your MacBook’s lid

Choose **… → MacBook lid → Open and closed lid**. Click **Turn on**, approve the macOS administrator prompt and wait for the green dot before closing the lid. macOS needs permission to change the system sleep setting temporarily. It handles your password.

In a user-reported test on 2027-01-02, the Mac stayed awake for five hours with the lid closed, including after the AI task finished.

Try a short task first. Support varies by Mac model and macOS version. **Keep your MacBook on a hard, well-ventilated surface. Turn off Mac Awake and let the Mac sleep before putting it in a bag.**

### Set a sleep timer

Click the timer and choose 1, 3, 5, 12 or 24 hours, or enter minutes. For two hours, enter **120** and click **Done**. If you see the crescent, click **Turn on** to start the countdown. If the bolt is already visible, the countdown starts immediately.

When time runs out, Mac Awake asks macOS to sleep even if your task is still running. It has no way to tell when a task finishes. Choose **No timer** to cancel the countdown.

### Work on battery

Choose **… → Power source → AC and battery**. At 15% battery or below, Mac Awake allows normal sleep. In **AC only** mode, unplugging the charger ends the session. Click **Turn on** again after changing power, lid or display settings.

### Add a shortcut

- **Dock** — drag Mac Awake from Applications to the apps section of the Dock.
- **Desktop** — select Mac Awake in Applications, press ⌘ + L and drag the alias to your desktop. Leave the app in Applications.

<a id="recovery-en"></a>
### If your Mac stays awake after you quit

Wait a few seconds. If closed-lid mode ended unexpectedly, run `pmset -g` in Terminal. Only if it shows `SleepDisabled 1` and you know Mac Awake enabled it, run `sudo pmset -a disablesleep 0` to restore normal sleep.

Mac Awake runs locally. It collects no analytics and connects to no AI services. Online tasks still depend on your connection and the service keeping your session active.

---

### Сборка из исходников / Build from source

macOS 13+ · Apple Command Line Tools (`xcode-select --install`)

```sh
./scripts/build.sh
"dist/Mac Awake.app/Contents/MacOS/MacAwake" --self-test
python3 scripts/test-watchdog.py
open "dist/Mac Awake.app"
```

[Журнал изменений / Changelog](CHANGELOG.md) · [GITHUB doublden](https://github.com/doublden) · © 2027 doublden
