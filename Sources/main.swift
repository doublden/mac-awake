import AppKit
import SwiftUI
import Foundation
import IOKit.pwr_mgt
import Darwin

func run(_ args: [String]) -> (Int32, String) {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
    p.arguments = args
    let pipe = Pipe()
    p.standardOutput = pipe
    p.standardError = pipe
    do { try p.run() } catch { return (-1, error.localizedDescription) }
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    p.waitUntilExit()
    return (p.terminationStatus, String(decoding: data, as: UTF8.self))
}

struct PowerSnapshot {
    let ac: Bool
    let percent: Int?
    static func parse(_ text: String) -> Self {
        let percent = text.range(of: #"\d{1,3}%"#, options: .regularExpression)
            .flatMap { Int(text[$0].dropLast()) }
        return .init(ac: text.contains("AC Power"), percent: percent)
    }
    static func current() -> Self { parse(run(["-g", "batt"]).1) }
}

func sleepDisabled(_ output: String) -> Bool? {
    for line in output.split(separator: "\n") {
        let fields = line.split(whereSeparator: \.isWhitespace)
        if fields.first?.lowercased() == "sleepdisabled", fields.count == 2 {
            return fields[1] == "1" ? true : fields[1] == "0" ? false : nil
        }
    }
    return nil
}

final class WakeController {
    private var systemAssertion: IOPMAssertionID = 0
    private var displayAssertion: IOPMAssertionID = 0
    var active: Bool { systemAssertion != 0 }
    var displayActive: Bool { displayAssertion != 0 }

    private func acquire(_ type: CFString, name: String, id: inout IOPMAssertionID) -> Bool {
        if id != 0 { return true }
        let result = IOPMAssertionCreateWithName(type, IOPMAssertionLevel(kIOPMAssertionLevelOn),
                                                name as CFString, &id)
        if result != kIOReturnSuccess { id = 0 }
        return result == kIOReturnSuccess && id != 0
    }

    func start(keepDisplayAwake: Bool) -> Bool {
        guard acquire(kIOPMAssertionTypePreventUserIdleSystemSleep as CFString,
                      name: "Mac Awake: keep system awake", id: &systemAssertion) else {
            stop()
            return false
        }
        if keepDisplayAwake {
            guard acquire(kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString,
                          name: "Mac Awake: keep display awake", id: &displayAssertion) else {
                stop()
                return false
            }
        } else {
            release(&displayAssertion)
        }
        return active && displayActive == keepDisplayAwake
    }

    private func release(_ id: inout IOPMAssertionID) {
        if id != 0, IOPMAssertionRelease(id) == kIOReturnSuccess { id = 0 }
    }

    func stop() {
        release(&displayAssertion)
        release(&systemAssertion)
    }
    deinit { stop() }
}

// Only fixed pmset commands are executed as root. No sudoers or persistent helper.
final class LidController {
    private var directory: URL?
    private var task: Process?
    private var output: Pipe?
    var helperRunning: Bool { task?.isRunning == true }
    var pendingOrActive: Bool { directory != nil }
    var flag: Bool? { sleepDisabled(run(["-g"]).1) }

    static let watchdog = #"""
    set -eu
    marker="$1"
    owner="$2"
    fail() { printf "%s\n" "$2" >&2; exit "$1"; }
    original=$(/usr/bin/pmset -g | /usr/bin/awk 'tolower($1)=="sleepdisabled" {print $2; exit}')
    [ "$original" = 0 ] || fail 21 "SleepDisabled baseline is not 0 (value: ${original:-missing})"
    [ -f "$marker" ] || fail 22 "Session marker missing"
    /bin/kill -0 "$owner" 2>/dev/null || fail 23 "App process is unavailable"
    restore() { /usr/bin/pmset -a disablesleep 0 >/dev/null 2>&1 || true; }
    trap restore EXIT
    trap 'exit 0' TERM INT HUP
    /usr/bin/pmset -a disablesleep 1 || fail 24 "pmset rejected disablesleep 1"
    for attempt in 1 2 3 4 5; do
      [ "$(/usr/bin/pmset -g | /usr/bin/awk 'tolower($1)=="sleepdisabled" {print $2; exit}')" = 1 ] && break
      /bin/sleep 0.2
    done
    [ "$(/usr/bin/pmset -g | /usr/bin/awk 'tolower($1)=="sleepdisabled" {print $2; exit}')" = 1 ] || fail 25 "pmset did not report SleepDisabled 1"
    launched=$(/bin/date +%s)
    while [ -f "$marker" ] && /bin/kill -0 "$owner" 2>/dev/null; do
      [ "$(/usr/bin/pmset -g | /usr/bin/awk 'tolower($1)=="sleepdisabled" {print $2; exit}')" = 1 ] || break
      IFS=' ' read -r deadline ac_only heartbeat < "$marker" || break
      case "$deadline" in ''|*[!0-9]*) break;; esac
      case "$ac_only" in 0|1) ;; *) break;; esac
      now=$(/bin/date +%s)
      case "$heartbeat" in ''|*[!0-9]*) break;; esac
      [ $((now-launched)) -lt 15 ] || [ $((now-heartbeat)) -lt 15 ] || break
      [ "$deadline" = 0 ] || [ "$now" -lt "$deadline" ] || break
      battery=$(/usr/bin/pmset -g batt)
      if ! printf '%s\n' "$battery" | /usr/bin/grep -q 'AC Power'; then
        [ "$ac_only" = 0 ] || break
        percent=$(printf '%s\n' "$battery" | /usr/bin/sed -nE 's/.*[[:space:]]([0-9]+)%;.*/\1/p' | /usr/bin/head -1)
        case "$percent" in ''|*[!0-9]*) break;; esac
        [ "$percent" -gt 15 ] || break
      fi
      /bin/sleep 1
    done
    """#

    private func appleString(_ text: String) -> String {
        "\"" + text.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\""
    }
    private func write(_ deadline: Date?, acOnly: Bool) throws {
        guard let directory else { return }
        let value = "\(deadline.map { Int($0.timeIntervalSince1970) } ?? 0) \(acOnly ? 1 : 0) \(Int(Date().timeIntervalSince1970))\n"
        try value.write(to: directory.appendingPathComponent("session"), atomically: true, encoding: .utf8)
    }
    static func shellCommand(source: String, marker: String, owner: Int32) -> String {
        func quoted(_ text: String) -> String { "'" + text.replacingOccurrences(of: "'", with: "'\\''") + "'" }
        let payload = Data(source.utf8).base64EncodedString()
        return "/bin/bash -c \"$(/usr/bin/printf '%s' " + quoted(payload) +
            " | /usr/bin/base64 -D)\" mac-awake " + quoted(marker) + " " + String(owner)
    }

    // Collect errors only after the foreground task exits, avoiding blocking the menu.
    func finishedDiagnostic() -> String? {
        guard let task, !task.isRunning else { return nil }
        let code = task.terminationStatus
        let contents = output?.fileHandleForReading.readDataToEndOfFile() ?? Data()
        self.task = nil
        output = nil
        let detail = String(decoding: contents, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
        return detail.isEmpty ? "Helper exited (code \(code))" : detail
    }

    func begin(deadline: Date?, acOnly: Bool) -> String? {
        guard !helperRunning else { return "Previous administrator request is still running. Cancel it and retry." }
        _ = finishedDiagnostic()
        guard flag == false else { return "SleepDisabled is already enabled or unavailable. Run sudo pmset -a disablesleep 0 only if you own the setting." }
        do {
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("mac-awake-" + UUID().uuidString, isDirectory: true)
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
            directory = url
            try write(deadline, acOnly: acOnly)
            let pid = ProcessInfo.processInfo.processIdentifier
            let path = url.appendingPathComponent("session").path
            let command = Self.shellCommand(source: Self.watchdog, marker: path, owner: pid)
            let script = "with timeout of 604800 seconds\n" +
                "do shell script " + appleString(command) + " with administrator privileges\nend timeout"
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
            process.arguments = ["-e", script]
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = pipe
            try process.run()
            task = process
            output = pipe
            return nil
        } catch { stop(); return error.localizedDescription }
    }
    func update(deadline: Date?, acOnly: Bool) -> Bool {
        do { try write(deadline, acOnly: acOnly); return true } catch { return false }
    }
    func stop() {
        guard let directory else { return }
        try? FileManager.default.removeItem(at: directory.appendingPathComponent("session"))
        try? FileManager.default.removeItem(at: directory)
        self.directory = nil
    }
    deinit { stop() }
}

enum Language: String { case ru, en }
enum PowerMode: String { case all, ac }
enum LidMode: String { case open, closed }

final class AwakeModel: ObservableObject {
    @Published var page = "main"
    @Published var custom = ""
    @Published var language: Language = .ru
    @Published var powerMode: PowerMode = .all
    @Published var lidMode: LidMode = .open
    @Published private(set) var keepDisplayAwake = true
    @Published private(set) var enabled = false
    @Published private(set) var busy = false
    @Published private(set) var message = ""
    @Published private(set) var deadline: Date?
    @Published private(set) var selectedMinutes: Int?
    @Published private(set) var remaining = ""
    var statusChanged: (() -> Void)?
    private let wake = WakeController()
    private let lid = LidController()
    private var tickTimer: Timer?
    private var startLimit: Date?
    private var stopLimit: Date?
    private var sleepAfterStop = false
    private var previouslySawFlag = false
    private let defaults = UserDefaults.standard
    init() {
        language = Language(rawValue: defaults.string(forKey: "language") ?? "") ?? .ru
        powerMode = PowerMode(rawValue: defaults.string(forKey: "powerMode") ?? "") ?? .all
        lidMode = LidMode(rawValue: defaults.string(forKey: "lidMode") ?? "") ?? .open
        keepDisplayAwake = defaults.object(forKey: "keepDisplayAwake") as? Bool ?? true
        tickTimer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(tickTimer!, forMode: .common)
    }
    func t(_ ru: String, _ en: String) -> String { language == .ru ? ru : en }
    func setLanguage(_ value: Language) { language = value; defaults.set(value.rawValue, forKey: "language"); statusChanged?() }
    func setPower(_ value: PowerMode) {
        guard value != powerMode else { return }
        if enabled || busy { stop() }
        powerMode = value; defaults.set(value.rawValue, forKey: "powerMode")
        message = t("Настройка сохранена", "Setting saved")
    }
    func setLid(_ value: LidMode) {
        guard value != lidMode else { return }
        if enabled || busy { stop() }
        lidMode = value; defaults.set(value.rawValue, forKey: "lidMode")
        message = t("Настройка сохранена", "Setting saved")
    }
    func setDisplay(_ value: Bool) {
        guard value != keepDisplayAwake else { return }
        // Both assertions belong to the same session. Changing settings retains the existing
        // stop-and-restart behavior, including any administrator-authenticated lid session.
        if enabled || busy { stop() }
        keepDisplayAwake = value
        defaults.set(value, forKey: "keepDisplayAwake")
        message = t("Настройка сохранена", "Setting saved")
    }
    func setTimer(_ minutes: Int?) {
        selectedMinutes = minutes
        deadline = enabled || busy ? minutes.map { Date().addingTimeInterval(Double($0) * 60) } : nil
        if lid.pendingOrActive, !lid.update(deadline: deadline, acOnly: powerMode == .ac) {
            stop(reason: t("Ошибка таймера", "Timer update failed"))
        }
        updateRemaining()
    }
    var actionTitle: String { enabled ? t("Выключить", "Turn off") : t("Включить", "Turn on") }
    var quitTitle: String { t("Выйти из Mac Awake", "Quit Mac Awake") }
    func setEnabled(_ value: Bool) {
        guard !busy, enabled != value else { return }
        if value { start() } else { stop() }
    }
    func toggle() { setEnabled(!enabled) }
    func start() {
        guard !busy, !enabled else { return }
        let p = PowerSnapshot.current()
        guard powerMode != .ac || p.ac else { message = t("Подключи питание", "Connect power"); return }
        guard p.ac || (p.percent ?? 0) > 15 else { message = t("Заряд должен быть выше 15%", "Battery must be above 15%"); return }
        message = ""
        deadline = selectedMinutes.map { Date().addingTimeInterval(Double($0) * 60) }
        guard wake.start(keepDisplayAwake: keepDisplayAwake) else {
            message = t("Не удалось включить защиту от сна. Попробуй ещё раз.", "Unable to prevent sleep. Please try again.")
            deadline = nil
            return
        }
        if lidMode == .closed {
            busy = true; statusChanged?()
            if let failure = lid.begin(deadline: nil, acOnly: powerMode == .ac) {
                stop(reason: failure); return
            }
            startLimit = Date().addingTimeInterval(180)
            message = t("Подтверди запрос администратора…", "Approve the administrator request…")
        } else {
            enabled = true; updateRemaining(); statusChanged?()
        }
    }
    func stop(reason: String = "", sleep: Bool = false) {
        let hadLid = lid.pendingOrActive
        lid.stop()
        wake.stop()
        enabled = false; busy = hadLid; startLimit = nil
        deadline = nil; remaining = ""; message = reason
        previouslySawFlag = false
        if sleep { selectedMinutes = nil }
        sleepAfterStop = sleep
        if hadLid { stopLimit = Date().addingTimeInterval(8) }
        else if sleep { requestSleep() }
        statusChanged?()
    }
    private func requestSleep() {
        sleepAfterStop = false
        DispatchQueue.global(qos: .utility).async {
            let result = run(["sleepnow"])
            if result.0 != 0 {
                DispatchQueue.main.async { self.message = self.t("Система отклонила немедленный сон", "System rejected immediate sleep") }
            }
        }
    }
    private func updateRemaining() {
        guard let deadline else { remaining = ""; return }
        let seconds = max(0, Int(ceil(deadline.timeIntervalSinceNow)))
        remaining = String(format: "%02d:%02d:%02d", seconds / 3600, (seconds % 3600) / 60, seconds % 60)
    }
    private func tick() {
        if let limit = stopLimit {
            if lid.flag == false {
                stopLimit = nil; busy = false; statusChanged?()
                if sleepAfterStop { requestSleep() }
            } else if Date() >= limit {
                stopLimit = nil; busy = false; sleepAfterStop = false
                message = t("Сон не восстановлен. Выполни sudo pmset -a disablesleep 0.", "Sleep not restored. Run sudo pmset -a disablesleep 0.")
                statusChanged?()
            }
            return
        }
        if let limit = startLimit {
            if let failure = lid.finishedDiagnostic() {
                stop(reason: t("Не удалось включить режим крышки: ", "Closed-lid setup failed: ") + failure)
                return
            }
            guard lid.update(deadline: nil, acOnly: powerMode == .ac) else {
                stop(reason: t("Не удалось обновить сеанс", "Unable to update session")); return
            }
            if lid.flag == true && lid.helperRunning {
                enabled = true; busy = false; startLimit = nil; previouslySawFlag = true
                deadline = selectedMinutes.map { Date().addingTimeInterval(Double($0) * 60) }
                _ = lid.update(deadline: deadline, acOnly: powerMode == .ac)
                message = ""; statusChanged?()
            } else if Date() >= limit {
                stop(reason: t("Время подтверждения истекло. Отмени запрос и попробуй снова.", "Authorization timed out. Cancel the request and try again."))
            }
            return
        }
        guard enabled else { return }
        if let deadline, Date() >= deadline {
            stop(reason: t("Таймер завершён", "Timer finished"), sleep: true); return
        }
        let p = PowerSnapshot.current()
        if powerMode == .ac && !p.ac { stop(reason: t("Питание отключено", "Power disconnected")); return }
        if !p.ac && (p.percent ?? 0) <= 15 { stop(reason: t("Защита аккумулятора · 15%", "Battery protection · 15%")); return }
        if lid.pendingOrActive && !lid.update(deadline: deadline, acOnly: powerMode == .ac) {
            stop(reason: t("Не удалось обновить сеанс", "Unable to update session")); return
        }
        if lidMode == .closed && previouslySawFlag {
            let diagnostic = lid.finishedDiagnostic()
            if diagnostic != nil || lid.flag != true {
                stop(reason: t("Системный режим отключён", "System mode stopped") + (diagnostic.map { ": " + $0 } ?? "")); return
            }
        }
        updateRemaining()
    }
    func shutdown() { lid.stop(); wake.stop(); tickTimer?.invalidate() }
}

// One size for every page prevents NSPopover from recentering around a changing intrinsic height.
private let panelSize = NSSize(width: 318, height: 300)

struct Panel: View {
    @ObservedObject var model: AwakeModel
    private var t: (String, String) -> String { model.t }
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                if model.page != "main" { icon("chevron.left", label: t("Назад", "Back")) { model.page = "main" } }
                Text(model.page == "settings" ? t("Настройки", "Settings") : model.page == "help" ? t("Справка", "Help") : model.page == "timer" ? t("Таймер сна", "Sleep timer") : "Mac Awake")
                    .font(.system(size: 14, weight: .semibold))
                Spacer()
                if model.page == "main" {
                    icon("timer", label: t("Таймер", "Timer")) { model.page = "timer" }
                    icon("questionmark.circle", label: t("Справка", "Help")) { model.page = "help" }
                    icon("ellipsis", label: t("Настройки", "Settings")) { model.page = "settings" }
                }
            }
            Divider()
            ScrollView(.vertical, showsIndicators: true) {
                Group {
                    switch model.page {
                    case "settings": settings
                    case "help": help
                    case "timer": timer
                    default: main
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, 3)
            }
            .id(model.page)
            .frame(maxHeight: .infinity)
        }
        .padding(18)
        .frame(width: panelSize.width, height: panelSize.height, alignment: .topLeading)
    }
    private func icon(_ name: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: name).font(.system(size: 15, weight: .medium)).frame(width: 25, height: 25) }
            .buttonStyle(.plain).help(label).accessibilityLabel(label)
    }
    private var main: some View {
        VStack(spacing: 12) {
            ZStack(alignment: .bottomTrailing) {
                Circle().fill(model.enabled ? Color.green.opacity(0.12) : Color.secondary.opacity(0.10)).frame(width: 68, height: 68)
                Image(systemName: model.enabled ? "bolt.fill" : "moon").font(.system(size: 33, weight: .medium))
                    .foregroundStyle(model.enabled ? Color.green : .secondary).frame(width: 68, height: 68)
                Circle().fill(model.enabled ? Color.green : Color.red).frame(width: 11, height: 11)
                    .overlay(Circle().stroke(Color(nsColor: .windowBackgroundColor), lineWidth: 2)).offset(x: -4, y: -4)
            }
            Text(model.enabled ? t("Mac Awake работает", "Mac Awake is running") : t("Mac Awake не работает", "Mac Awake is not running"))
                .font(.system(size: 18, weight: .semibold)).multilineTextAlignment(.center)
            if model.busy { ProgressView().controlSize(.small) }
            if model.enabled {
                Text(model.keepDisplayAwake ? t("Экран не гаснет от бездействия", "Idle display sleep is prevented")
                     : t("Mac не засыпает, экран может погаснуть", "Mac stays awake; display may turn off"))
                    .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
            if !model.remaining.isEmpty { Label(model.remaining, systemImage: "timer").font(.system(.subheadline, design: .monospaced)).monospacedDigit().foregroundStyle(.secondary) }
            else if let minutes = model.selectedMinutes { Text(t("Таймер: \(minutes) мин", "Timer: \(minutes) min")).font(.caption).foregroundStyle(.secondary) }
            if !model.message.isEmpty { Text(model.message).font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center).textSelection(.enabled) }
            Button { model.toggle() } label: {
                Text(model.actionTitle)
                    .font(.system(size: 15, weight: .semibold)).frame(maxWidth: .infinity).padding(.vertical, 7)
            }
            .buttonStyle(.borderedProminent).tint(model.enabled ? Color.secondary : Color.accentColor).disabled(model.busy)
        }.frame(maxWidth: .infinity)
    }
    private var settings: some View {
        VStack(alignment: .leading, spacing: 13) {
            Text(t("Источник питания", "Power source")).font(.subheadline.weight(.semibold))
            Picker("", selection: Binding(get: { model.powerMode }, set: { model.setPower($0) })) {
                Text(t("От сети и батареи", "AC and battery")).tag(PowerMode.all)
                Text(t("Только от сети", "AC only")).tag(PowerMode.ac)
            }.pickerStyle(.radioGroup).labelsHidden()
            Divider()
            Text(t("Крышка MacBook", "MacBook lid")).font(.subheadline.weight(.semibold))
            Picker("", selection: Binding(get: { model.lidMode }, set: { model.setLid($0) })) {
                Text(t("Только открытая", "Open lid only")).tag(LidMode.open)
                Text(t("Открытая и закрытая", "Open and closed lid")).tag(LidMode.closed)
            }.pickerStyle(.radioGroup).labelsHidden()
            Text(t("Закрытая крышка требует пароль администратора. При изменении режима активная сессия остановится.", "Closed-lid mode requires admin approval. Changing the mode stops an active session."))
                .font(.caption).foregroundStyle(.secondary)
            Divider()
            Text(t("Экран", "Display")).font(.subheadline.weight(.semibold))
            Toggle(t("Не выключать экран", "Keep display awake"),
                   isOn: Binding(get: { model.keepDisplayAwake }, set: { model.setDisplay($0) }))
                .toggleStyle(.checkbox)
            Text(t("Блокировка, заставка и запрос пароля регулируются macOS. При закрытии крышки встроенный дисплей гаснет.",
                   "macOS controls screen locking, the screen saver and password prompts. Closing the lid turns off the built-in display."))
                .font(.caption).foregroundStyle(.secondary)
            Link(t("Настройки блокировки (инструкция Apple)", "Lock Screen settings (Apple guide)"),
                 destination: URL(string: model.t("https://support.apple.com/ru-ru/guide/mac-help/mchlp2270/mac",
                                                 "https://support.apple.com/en-us/guide/mac-help/mchlp2270/mac"))!)
                .font(.caption)
            Divider()
            Text(t("Язык", "Language")).font(.subheadline.weight(.semibold))
            Picker("", selection: Binding(get: { model.language }, set: { model.setLanguage($0) })) {
                Text("Русский").tag(Language.ru)
                Text("English").tag(Language.en)
            }.pickerStyle(.segmented).labelsHidden()
            Divider()
            Button(model.quitTitle) { NSApplication.shared.terminate(nil) }.buttonStyle(.plain).foregroundStyle(.secondary)
        }.disabled(model.busy)
    }
    private var timer: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(t("Отключить защиту и перевести Mac в сон через:", "Turn off protection and put Mac to sleep after:")).font(.caption).foregroundStyle(.secondary)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach([1,3,5,12,24], id: \.self) { hours in
                    Button { model.setTimer(hours * 60); model.page = "main" } label: {
                        Text("\(hours) " + t("ч", "h")).frame(maxWidth: .infinity)
                    }.buttonStyle(.borderedProminent).tint(model.selectedMinutes == hours * 60 ? .accentColor : .secondary)
                }
                Button(t("Без таймера", "No timer")) { model.setTimer(nil); model.page = "main" }
                    .font(.caption).buttonStyle(.bordered)
            }
            Divider()
            Text(t("Своё время (минуты)", "Custom time (minutes)")).font(.subheadline.weight(.semibold))
            HStack {
                TextField("90", text: $model.custom).textFieldStyle(.roundedBorder)
                Button(t("Готово", "Done")) { if let n = Int(model.custom), (1...10080).contains(n) { model.setTimer(n); model.page = "main" } }
                    .disabled(!(Int(model.custom).map { (1...10080).contains($0) } ?? false))
            }
            Text(t("Если приложение выключено, отсчёт начнётся после включения.", "If the app is off, the countdown starts when you turn it on.")).font(.caption).foregroundStyle(.secondary)
        }.disabled(model.busy)
    }
    private var help: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(t("Mac Awake не даёт Mac уснуть, пока ты отошёл. Можно оставить ИИ-помощника за работой, собрать проект или скачать большой файл.", "Mac Awake keeps your Mac awake while you step away. Let an AI assistant finish a task, build a project or download a large file."))
            Text(t("Нажми «Включить». По умолчанию Mac Awake удерживает от сна и Mac, и экран. В настройках можно разрешить экрану гаснуть.", "Click Turn on. By default, Mac Awake keeps both your Mac and its display awake. Settings let the display turn off."))
            Text(t("Заставка и запрос пароля при погасшем экране регулируются в системных настройках «Экран блокировки». Mac Awake не снимает пароль и не отменяет ручную блокировку.", "Screen saver and password behavior are controlled by macOS Lock Screen settings. Mac Awake does not remove passwords or undo manual locking."))
            Text(t("Хочешь закрыть крышку? Перед включением открой «…» и выбери «Открытая и закрытая». Подтверди запрос macOS и дождись зелёной точки.", "Want to close the lid? Before turning on, open … and choose Open and closed lid. Approve the macOS prompt and wait for the green dot."))
            Text(t("Таймер задаёт время до сна. Чтобы вернуть обычный режим сна или выйти из приложения, нажми правой кнопкой на значок в строке меню.", "Set the timer to put your Mac to sleep later. Right-click the menu bar icon to restore normal sleep or quit the app."))
            Text(t("На батарее Mac Awake выключается при 15% заряда. Оставь Mac на твёрдой поверхности с доступом воздуха. Не убирай работающий ноутбук в сумку.", "On battery, Mac Awake turns off at 15%. Keep your Mac on a hard, ventilated surface. Never put it in a bag while running."))
                .foregroundStyle(.secondary)
            Link(t("Инструкция и восстановление сна", "Guide and sleep recovery"), destination: URL(string: "https://github.com/doublden/mac-awake" + t("#recovery-ru", "#recovery-en"))!)
            Divider()
            Link("GITHUB doublden", destination: URL(string: "https://github.com/doublden")!)
            Text("Mac Awake " + (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.1") + " · © 2027 doublden").font(.caption).foregroundStyle(.secondary)
        }.font(.system(size: 12)).fixedSize(horizontal: false, vertical: true)
    }
}

func trayImage(active: Bool) -> NSImage {
    let size = NSSize(width: 24, height: 22)
    let image = NSImage(size: size, flipped: false) { _ in
        let symbol = NSImage(systemSymbolName: active ? "bolt.fill" : "moon", accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: 13, weight: .semibold))
        if let symbol {
            let rect = NSRect(x: (24 - symbol.size.width)/2, y: 6, width: symbol.size.width, height: symbol.size.height)
            let tinted = NSImage(size: symbol.size, flipped: false) { r in
                symbol.draw(in: r)
                NSColor.white.withAlphaComponent(active ? 1.0 : 0.65).set()
                r.fill(using: .sourceIn)
                return true
            }
            tinted.draw(in: rect)
        }
        (active ? NSColor.systemGreen : NSColor.systemRed).setFill()
        NSBezierPath(ovalIn: NSRect(x: 10, y: 1, width: 4, height: 4)).fill()
        return true
    }
    image.isTemplate = false
    return image
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    let model = AwakeModel()
    let status = NSStatusBar.system.statusItem(withLength: 25)
    let popover = NSPopover()
    func applicationDidFinishLaunching(_ notification: Notification) {
        popover.behavior = .transient
        popover.animates = true
        let controller = NSHostingController(rootView: Panel(model: model))
        controller.sizingOptions = []
        controller.view.frame = NSRect(origin: .zero, size: panelSize)
        popover.contentViewController = controller
        popover.contentSize = panelSize
        status.button?.target = self
        status.button?.action = #selector(statusClicked)
        status.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        model.statusChanged = { [weak self] in self?.refresh() }
        refresh()
        // Closed-lid mode always requires an explicit action; do not request authorization on launch.
    }
    func refresh() {
        status.button?.image = trayImage(active: model.enabled)
        status.button?.toolTip = model.enabled ? model.t("Mac Awake работает", "Mac Awake is running") : model.t("Mac Awake не работает", "Mac Awake is not running")
        status.button?.setAccessibilityLabel(status.button?.toolTip ?? "Mac Awake")
    }
    @objc private func statusClicked() {
        let event = NSApp.currentEvent
        guard event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true else {
            showPanel()
            return
        }
        guard let button = status.button, let event else { return }
        popover.close()
        // A temporary menu leaves the status button's normal left click intact.
        NSMenu.popUpContextMenu(quickMenu(), with: event, for: button)
    }
    func quickMenu() -> NSMenu {
        let menu = NSMenu()
        menu.autoenablesItems = false
        let item = menu.addItem(withTitle: model.actionTitle, action: model.enabled ? #selector(turnOff) : #selector(turnOn), keyEquivalent: "")
        item.target = self
        item.isEnabled = !model.busy
        menu.addItem(.separator())
        menu.addItem(withTitle: model.quitTitle,
                     action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q").target = NSApp
        return menu
    }
    // The timer or power policy can end the session while the menu is open.
    @objc private func turnOff() {
        model.setEnabled(false)
    }
    @objc private func turnOn() {
        guard !model.enabled, !model.busy else { return }
        model.setEnabled(true)
        if !model.enabled && !model.busy && !popover.isShown { showPanel() }
    }
    @objc func showPanel() {
        guard let button = status.button else { return }
        if popover.isShown { popover.performClose(nil) }
        else {
            model.page = "main"
            popover.contentSize = panelSize
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool { showPanel(); return false }
    func applicationWillTerminate(_ notification: Notification) { model.shutdown() }
}

if CommandLine.arguments.contains("--self-test") {
    func check(_ condition: @autoclosure () -> Bool, _ name: String) {
        if !condition() { print("FAIL: \(name)"); exit(1) }
    }
    let wake = WakeController()
    let pid = ProcessInfo.processInfo.processIdentifier
    func registered(_ name: String) -> Bool {
        run(["-g", "assertions"]).1.split(separator: "\n").contains {
            $0.contains("pid \(pid)(") && $0.contains(name)
        }
    }
    func systemRegistered() -> Bool { registered("Mac Awake: keep system awake") }
    func displayRegistered() -> Bool { registered("Mac Awake: keep display awake") }
    check(wake.start(keepDisplayAwake: true), "both assertions created")
    check(systemRegistered() && displayRegistered(), "both assertions visible in pmset")
    check(wake.start(keepDisplayAwake: true), "repeated start")
    check(wake.start(keepDisplayAwake: false), "system-only mode")
    check(systemRegistered() && !displayRegistered(), "display assertion released independently")
    check(wake.start(keepDisplayAwake: true), "display assertion reacquired")
    check(systemRegistered() && displayRegistered(), "display restored")
    wake.stop()
    check(!wake.active && !wake.displayActive && !systemRegistered() && !displayRegistered(), "both assertions released")
    check(PowerSnapshot.parse("Now drawing from 'AC Power'\n -InternalBattery-0 100%; charging;").ac, "AC parse")
    check(PowerSnapshot.parse("Now drawing from 'Battery Power'\n -InternalBattery-0 15%; discharging;").percent == 15, "battery parse")
    check(sleepDisabled("SleepDisabled\t\t1") == true, "closed state")
    check(sleepDisabled("SleepDisabled\t\t0") == false, "open state")
    check(sleepDisabled("unknown") == nil, "unavailable state")
    let sh = Process()
    sh.executableURL = URL(fileURLWithPath: "/bin/bash")
    sh.arguments = ["-n", "-c", LidController.watchdog]
    try! sh.run(); sh.waitUntilExit()
    check(sh.terminationStatus == 0, "watchdog syntax")
    let shell = Process()
    shell.executableURL = URL(fileURLWithPath: "/bin/sh")
    let expected = "path with ' apostrophe and space"
    shell.arguments = ["-c", LidController.shellCommand(source: "printf '%s' \"$1\"", marker: expected, owner: 123)]
    let pipe = Pipe()
    shell.standardOutput = pipe
    try! shell.run()
    let decoded = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
    shell.waitUntilExit()
    check(shell.terminationStatus == 0 && decoded == expected, "encoded shell command and path escaping")
    let model = AwakeModel()
    model.lidMode = .open
    model.powerMode = .all
    let power = PowerSnapshot.current()
    if power.ac || (power.percent ?? 0) > 15 {
        for language in [Language.ru, .en] {
            model.language = language
            check(model.actionTitle == (language == .ru ? "Включить" : "Turn on"), "start title")
            check(model.quitTitle == (language == .ru ? "Выйти из Mac Awake" : "Quit Mac Awake"), "quit title")
            model.setEnabled(true)
            check(model.enabled && systemRegistered(), "start open-lid session")
            check(displayRegistered() == model.keepDisplayAwake, "display follows saved preference")
            check(model.actionTitle == (language == .ru ? "Выключить" : "Turn off"), "stop title")
            model.setEnabled(false)
            model.setEnabled(false)
            check(!model.enabled && !systemRegistered() && !displayRegistered(), "stop and stale menu action")
        }
        model.start()
        model.shutdown()
        check(!systemRegistered() && !displayRegistered(), "quit releases both assertions")
    }
    print("PASS: menu commands (RU/EN), shutdown, system/display assertions, power and flag parsing, watchdog syntax, command encoding")
    exit(0)
}
let app = NSApplication.shared
let delegate = AppDelegate()
app.setActivationPolicy(.accessory)
app.delegate = delegate
app.run()
