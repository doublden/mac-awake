import AppKit
import IOKit.pwr_mgt
import Foundation

private let appName = "Mac Awake"

final class WakeController {
    private var system: IOPMAssertionID = 0
    private var display: IOPMAssertionID = 0
    private(set) var error: String?
    var active: Bool { system != 0 }
    var displayActive: Bool { display != 0 }

    private func acquire(_ type: String, name: String, id: inout IOPMAssertionID) -> Bool {
        if id != 0 { return true }
        var newID: IOPMAssertionID = 0
        let result = IOPMAssertionCreateWithName(type as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn), name as CFString, &newID)
        guard result == kIOReturnSuccess, newID != 0 else {
            error = "Ошибка IOKit: \(result)"
            return false
        }
        id = newID
        return true
    }

    private func release(_ id: inout IOPMAssertionID) {
        guard id != 0 else { return }
        let result = IOPMAssertionRelease(id)
        if result == kIOReturnSuccess { id = 0 }
        else { error = "Не удалось освободить запрос: \(result)" }
    }

    func setActive(_ enabled: Bool) {
        error = nil
        if enabled {
            _ = acquire(kIOPMAssertionTypePreventUserIdleSystemSleep,
                name: "Mac Awake: keep system awake", id: &system)
        } else {
            release(&display)
            release(&system)
        }
    }

    func setDisplay(_ enabled: Bool) {
        error = nil
        if enabled && active {
            _ = acquire(kIOPMAssertionTypePreventUserIdleDisplaySleep,
                name: "Mac Awake: keep display awake", id: &display)
        } else {
            release(&display)
        }
    }

    deinit {
        if display != 0 { IOPMAssertionRelease(display) }
        if system != 0 { IOPMAssertionRelease(system) }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let wake = WakeController()
    private let status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let menu = NSMenu()
    private let stateItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let hintItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let toggleItem = NSMenuItem(title: "", action: #selector(toggle), keyEquivalent: "")
    private let displayItem = NSMenuItem(title: "Не выключать экран", action: #selector(toggleDisplay), keyEquivalent: "")

    func applicationDidFinishLaunching(_ notification: Notification) {
        menu.autoenablesItems = false
        stateItem.isEnabled = false
        hintItem.isEnabled = false
        toggleItem.target = self
        displayItem.target = self
        menu.addItem(stateItem)
        menu.addItem(hintItem)
        menu.addItem(.separator())
        menu.addItem(toggleItem)
        menu.addItem(displayItem)
        menu.addItem(.separator())
        let quit = NSMenuItem(title: "Выйти из Mac Awake", action: #selector(quitApp), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)
        status.menu = menu
        wake.setActive(true)
        refresh()
    }

    private func refresh() {
        let enabled = wake.active
        let symbol = enabled ? "bolt.circle.fill" : "moon.circle"
        let description = enabled ? "Mac Awake: сон отключён" : "Mac Awake: сон разрешён"
        let icon = NSImage(systemSymbolName: symbol, accessibilityDescription: description)
        icon?.isTemplate = true
        status.button?.image = icon
        if icon == nil { status.button?.title = enabled ? "⚡" : "☾" }
        status.button?.toolTip = wake.error ?? description
        stateItem.title = enabled ? "● Mac Awake включён" : "○ Mac Awake выключен"
        hintItem.title = wake.error ?? (enabled ? "Работает и от аккумулятора" : "Обычный режим сна")
        toggleItem.title = enabled ? "Разрешить сон" : "Не давать Mac засыпать"
        toggleItem.isEnabled = true
        displayItem.state = wake.displayActive ? .on : .off
        displayItem.isEnabled = enabled
    }

    @objc private func toggle() {
        wake.setActive(!wake.active)
        refresh()
    }

    @objc private func toggleDisplay() {
        wake.setDisplay(!wake.displayActive)
        refresh()
    }

    @objc private func quitApp() { NSApplication.shared.terminate(nil) }
    func applicationWillTerminate(_ notification: Notification) { wake.setActive(false) }
}

if CommandLine.arguments.contains("--self-test") {
    func assertions() -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
        process.arguments = ["-g", "assertions"]
        let pipe = Pipe()
        process.standardOutput = pipe
        do { try process.run() } catch { print("FAIL: pmset: \(error)"); exit(1) }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { print("FAIL: pmset"); exit(1) }
        return String(decoding: data, as: UTF8.self)
    }
    func registered(_ name: String) -> Bool {
        let pid = ProcessInfo.processInfo.processIdentifier
        return assertions().split(separator: "\n").contains {
            $0.contains("pid \(pid)(") && $0.contains(name)
        }
    }
    let wake = WakeController()
    wake.setActive(true)
    guard wake.active, wake.error == nil else { print("FAIL: \(wake.error ?? "system")"); exit(1) }
    guard registered("Mac Awake: keep system awake") else { print("FAIL: pmset system"); exit(1) }
    wake.setDisplay(true)
    guard wake.displayActive, wake.error == nil else { print("FAIL: \(wake.error ?? "display")"); exit(1) }
    guard registered("Mac Awake: keep display awake") else { print("FAIL: pmset display"); exit(1) }
    wake.setDisplay(false)
    guard wake.active, !wake.displayActive, wake.error == nil else { print("FAIL: display release"); exit(1) }
    guard !registered("Mac Awake: keep display awake") else { print("FAIL: pmset display release"); exit(1) }
    wake.setActive(false)
    guard !wake.active, !wake.displayActive, wake.error == nil else { print("FAIL: system release"); exit(1) }
    guard !registered("Mac Awake: keep system awake") else { print("FAIL: pmset system release"); exit(1) }
    print("PASS: system/display assertions verified by pmset, independent toggle, release")
    exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.setActivationPolicy(.accessory)
app.delegate = delegate
app.run()
