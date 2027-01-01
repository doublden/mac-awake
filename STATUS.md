# Mac Awake 1.0.1 · обновлено / updated 2027-01-02

[Установка и настройка](README.md) · [Installation and settings](README.md#english)

## Русский

Готовая сборка для Mac с чипом Apple и macOS 13 или новее находится в папке [downloads](downloads). Приложение подписано локально. Нотариальной проверки Apple нет.

Проверены сборка, подпись после распаковки, названия и логика команд на двух языках, включение и снятие обоих системных запросов (сон системы и дисплея), переключение в режим только сна системы и повторное включение дисплея. В тестах с имитацией питания проверены таймер, отключение зарядки, порог 15% и сохранение чужих настроек сна.

**Проверка на реальном Mac (02.01.2027): пройдена.** По отчёту пользователя, Mac оставался в рабочем состоянии пять часов с закрытой крышкой, в том числе после завершения задачи ИИ. Источник питания и точный момент завершения задачи не уточнялись.

Политика запроса пароля и заставка не изменяются. Длительный физический тест дисплея пока не проведён. Фактический переход в сон по таймеру и работа с закрытой крышкой зависят от macOS и модели Mac. Перед долгой задачей проверь выбранный режим на своём компьютере.

## English

The [downloads](downloads) folder contains the Apple silicon build for macOS 13 and later. It is signed locally and has not been notarized by Apple.

Checks cover the build, signature after extraction, menu labels and command logic in both languages, and system and display idle-sleep assertion creation, independent display release, reactivation and full release. Simulated tests cover the timer, unplugging, the 15% battery threshold and existing sleep settings.

**Real-world Mac test (2027-01-02): passed.** The user reported that the Mac continued running for five hours with the lid closed, including after the AI task finished. Power source and exact task completion time were not reported.

Password and screen saver settings remain unchanged; a prolonged physical display-idle test has not been completed. Timer sleep and closed-lid behavior depend on your Mac and macOS version. Test your settings before leaving a long task unattended.
