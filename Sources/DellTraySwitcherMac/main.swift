import AppKit
import Foundation

struct AppConfig {
    let display: Int
    let inputs: [(code: String, label: String)]
    let commandTemplate: String
}

final class DellTraySwitcherApp: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var config: AppConfig = DellTraySwitcherApp.defaultConfig()
    private var scriptDirectory: URL = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        scriptDirectory = Self.findAppDirectory()
        config = loadConfig()
        setupStatusItem()
    }

    private func setupStatusItem() {
        if let existingItem = statusItem {
            NSStatusBar.system.removeStatusItem(existingItem)
        }
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            let iconPath = scriptDirectory.appendingPathComponent("dellicon.png").path
            if
                let image = NSImage(contentsOfFile: iconPath),
                let templateImage = Self.makeMenuBarTemplateImage(from: image)
            {
                button.image = templateImage
            } else {
                button.title = "Dell"
            }
        }

        let menu = NSMenu()
        let titleItem = NSMenuItem(title: "Switch Input:", action: nil, keyEquivalent: "")
        titleItem.isEnabled = false
        menu.addItem(titleItem)

        for (code, label) in config.inputs {
            let item = NSMenuItem(title: label, action: #selector(onInputSelected(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = code
            menu.addItem(item)
        }

        menu.addItem(NSMenuItem.separator())

        let reloadItem = NSMenuItem(title: "Reload Config", action: #selector(reloadConfig), keyEquivalent: "r")
        reloadItem.target = self
        menu.addItem(reloadItem)

        let quitItem = NSMenuItem(title: "Quit", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    @objc private func onInputSelected(_ sender: NSMenuItem) {
        guard let code = sender.representedObject as? String else { return }
        guard let inputValue = Self.parseInputCode(code) else {
            fputs("Invalid input code: \(code)\n", stderr)
            return
        }

        let process = Process()
        let command = config.commandTemplate
            .replacingOccurrences(of: "{display}", with: "\(config.display)")
            .replacingOccurrences(of: "{input}", with: "\(inputValue)")

        process.executableURL = URL(fileURLWithPath: "/bin/zsh")
        process.arguments = ["-lc", command]
        let stderrPipe = Pipe()
        process.standardError = stderrPipe

        do {
            try process.run()
            process.waitUntilExit()
            if process.terminationStatus != 0 {
                let stderrData = stderrPipe.fileHandleForReading.readDataToEndOfFile()
                let stderrText = String(data: stderrData, encoding: .utf8) ?? ""
                if !stderrText.isEmpty {
                    fputs(stderrText, stderr)
                }
                fputs("Command failed with status \(process.terminationStatus)\n", stderr)
            }
        } catch {
            fputs("Failed to execute command: \(error)\n", stderr)
        }
    }

    @objc private func reloadConfig() {
        config = loadConfig()
        setupStatusItem()
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }

    private func loadConfig() -> AppConfig {
        let configPath = scriptDirectory.appendingPathComponent("config.json")
        guard
            let data = try? Data(contentsOf: configPath),
            let raw = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else {
            return Self.defaultConfig()
        }

        let display = raw["display"] as? Int ?? 1
        let commandTemplate = raw["command"] as? String ?? Self.defaultCommandTemplate()
        var entries: [(String, String)] = []

        for (key, value) in raw {
            if key == "display" || key == "bus" || key == "command" { continue }
            guard let label = value as? String else { continue }
            entries.append((key, label))
        }

        entries.sort { lhs, rhs in
            (Self.parseInputCode(lhs.0) ?? Int.max) < (Self.parseInputCode(rhs.0) ?? Int.max)
        }

        if entries.isEmpty {
            return AppConfig(display: display, inputs: Self.defaultConfig().inputs, commandTemplate: commandTemplate)
        }
        return AppConfig(display: display, inputs: entries, commandTemplate: commandTemplate)
    }

    private static func defaultConfig() -> AppConfig {
        AppConfig(
            display: 1,
            inputs: [
                ("0x0f", "DisplayPort 1"),
                ("0x11", "HDMI 1"),
                ("0x12", "HDMI 2"),
                ("0x1b", "USB-C")
            ],
            commandTemplate: Self.defaultCommandTemplate()
        )
    }

    private static func defaultCommandTemplate() -> String {
        let candidates = [
            "/opt/homebrew/bin/m1ddc",
            "/usr/local/bin/m1ddc"
        ]
        if candidates.contains(where: { FileManager.default.fileExists(atPath: $0) }) {
            return "m1ddc display {display} set input {input}"
        }
        return "ddcctl -d {display} -i {input}"
    }

    private static func parseInputCode(_ code: String) -> Int? {
        let trimmed = code.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasPrefix("0x") || trimmed.hasPrefix("0X") {
            return Int(trimmed.dropFirst(2), radix: 16)
        }
        return Int(trimmed)
    }

    private static func findAppDirectory() -> URL {
        let fm = FileManager.default
        let cwd = URL(fileURLWithPath: fm.currentDirectoryPath)
        let exeDir = URL(fileURLWithPath: CommandLine.arguments.first ?? fm.currentDirectoryPath)
            .deletingLastPathComponent()

        let candidates = [
            cwd,
            exeDir,
            exeDir.deletingLastPathComponent(),
            exeDir.deletingLastPathComponent().deletingLastPathComponent()
        ]

        for dir in candidates {
            let iconPath = dir.appendingPathComponent("dellicon.png").path
            let configPath = dir.appendingPathComponent("config.json").path
            if fm.fileExists(atPath: iconPath) || fm.fileExists(atPath: configPath) {
                return dir
            }
        }

        return cwd
    }

    private static func makeMenuBarTemplateImage(from source: NSImage) -> NSImage? {
        let size = NSSize(width: 18, height: 18)
        let template = NSImage(size: size)
        template.lockFocus()
        defer { template.unlockFocus() }

        let rect = NSRect(origin: .zero, size: size)
        NSColor.white.setFill()
        rect.fill()
        source.draw(in: rect, from: .zero, operation: .destinationIn, fraction: 1.0)
        template.isTemplate = true
        return template
    }
}

let app = NSApplication.shared
let delegate = DellTraySwitcherApp()
app.delegate = delegate
app.run()
