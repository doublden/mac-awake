# Журнал версий — Mac Awake

Блог разработки: новые записи добавляются сверху, история предыдущих версий сохраняется.

## 0.2.1 — 2027-01-01

### Исправления / Fixes
- Пользователь сообщил, что режим закрытой крышки не включается.
- Removed detached nohup launch: the authorized watchdog is now a tracked foreground process with actual exit status and error output.
- Безопасное кодирование команды, heartbeat во время авторизации, ожидание до 180 секунд, повторная проверка флага.
- Диагностика доступна в интерфейсе, версия отображается в справке.
- Исправлено изменение размера меню: справка, настройки и таймер используют один popover с фиксированными размерами и прокруткой, не меняя привязку к значку.

### Проверки / Checks
- Swift build, signing, IOKit, shell syntax, shell encoding and path escaping, simulated watchdog.
- Реальная авторизация и закрытие крышки в новой версии ещё не подтверждены.

## 0.2.0 — 2027-01-01

### Новые возможности / New
- Новый минимальный popover: один переключатель, статус с цветной точкой, настройки, справка.
- English/Russian, persistent settings, AC/battery and lid modes, sleep timer.
- Белая молния, полупрозрачный полумесяц, зелёная/красная точки; оригинальная иконка .app.
- Closed-lid mode using an authorized, limited watchdog; battery protection at 15%.
- Двуязычные инструкции по установке, Dock, Spotlight и ярлыку.

### Проверки / Checks
- Swift build, plist, ad-hoc signing, system assertion and power parsing.
- User manually confirmed the closed-lid diagnostic on their Mac.
- Mock watchdog: start/stop, timer, AC-only, battery cutoff and preserving pre-existing global settings — passed.
- Local Finder alias and archive prepared.

### Ограничения / Limitations
- Реальный встроенный режим с правами администратора, визуальный интерфейс и сон по таймеру требуют пользовательской проверки.
- Private GitHub synchronization pending.

### Следующий шаг / Next
- Verify UI, closed-lid integration and timer on the Mac; sync repository.

## 0.1.0 — 2027-01-01

### Новые возможности
- Нативное меню macOS без Dock, удержание системы на сети и батарее, отдельный режим экрана, индикация и выход.
- Сборка .app для Apple Silicon с локальной подписью.

### Проверки
- Сборка, проверка Info.plist и подписи.
- IOKit и pmset: создание, проверка и освобождение обоих системных запросов.

### Ограничения
- Запуск процесса подтверждён через pmset; визуальная проверка меню и реальная продолжительная работа от батареи не проведены.
- Крышка, ручной сон и разряд не блокируются.
- Приватный GitHub-репозиторий пока не создан.

### Следующий шаг
- Запуск через Finder, проверка от аккумулятора; синхронизация с GitHub.

## 0.0.0 — 2027-01-01 (подготовка)

### Сделано
- Создана структура приложения и документация.

### Проверки
- Приложение ещё не реализовано.

### Ограничения
- Стек, требования и интеграции не определены.

### Следующий шаг
- Согласовать MVP и начать разработку.
