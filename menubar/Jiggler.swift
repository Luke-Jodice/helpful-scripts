// Menu bar switch for mouse_jiggler.py. Build and install with ./menubar/build.sh
import AppKit
import ServiceManagement

// Runs the script, and exits it if this app goes away (stdin closes), even after
// a crash or force quit, so the jiggler can never be left running with no switch.
let wrapper = """
import os, runpy, sys, threading
threading.Thread(target=lambda: (sys.stdin.read(), os._exit(0)), daemon=True).start()
sys.argv = sys.argv[1:]
runpy.run_path(sys.argv[0], run_name="__main__")
"""

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    let status = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    let toggle = NSMenuItem(title: "", action: #selector(toggleJiggler), keyEquivalent: "")
    let login = NSMenuItem(title: "Open at Login", action: #selector(toggleLogin), keyEquivalent: "")
    var process: Process?
    var error: String?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let menu = NSMenu()
        menu.delegate = self
        toggle.target = self
        login.target = self
        menu.items = [status, toggle, .separator(), login,
                      NSMenuItem(title: "Quit Jiggler",
                                 action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")]
        item.menu = menu
        refresh()
    }

    func menuWillOpen(_ menu: NSMenu) { refresh() }

    func refresh() {
        let on = process != nil
        status.title = error ?? (on ? "Jiggler is on" : "Jiggler is off")
        toggle.title = on ? "Turn Off" : "Turn On"
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        let image = NSImage(systemSymbolName: on ? "cursorarrow.motionlines" : "cursorarrow",
                            accessibilityDescription: status.title)
        image?.isTemplate = true
        item.button?.image = image
        item.button?.appearsDisabled = !on
    }

    @objc func toggleJiggler() {
        if let running = process {
            process = nil
            running.terminate()
        } else {
            start()
        }
        refresh()
    }

    func start() {
        error = nil
        // Without Accessibility access macOS silently ignores the mouse moves.
        let prompt = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        guard AXIsProcessTrustedWithOptions([prompt: true] as CFDictionary) else {
            error = "Allow Jiggler in Accessibility settings"
            return
        }
        guard let python = Bundle.main.object(forInfoDictionaryKey: "PythonPath") as? String,
              let script = Bundle.main.path(forResource: "mouse_jiggler", ofType: "py") else {
            error = "App is incomplete: run build.sh again"
            return
        }

        let child = Process()
        let errors = Pipe()
        child.executableURL = URL(fileURLWithPath: python)
        child.arguments = ["-c", wrapper, script]
        child.standardInput = Pipe()
        child.standardOutput = FileHandle.nullDevice
        child.standardError = errors
        child.terminationHandler = { [weak self] ended in
            let output = String(decoding: errors.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
            DispatchQueue.main.async {
                // Turning it off clears `process` first, so this only reports surprises.
                guard let self, self.process === ended else { return }
                self.process = nil
                self.error = output.contains("FailSafeException")
                    ? "Stopped: mouse hit a screen corner"
                    : "Stopped: " + (output.split(separator: "\n").last.map { String($0.prefix(80)) } ?? "unknown error")
                self.refresh()
            }
        }
        do {
            try child.run()
            process = child
        } catch {
            self.error = "Could not start Python: run build.sh again"
        }
    }

    @objc func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            self.error = "Login setting failed: \(error.localizedDescription)"
        }
        refresh()
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
