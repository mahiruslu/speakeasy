import AppKit

let arguments = CommandLine.arguments
if let index = arguments.firstIndex(of: "--snapshot"), arguments.count > index + 1 {
    let directory = arguments[index + 1]
    MainActor.assumeIsolated { SettingsSnapshot.render(to: directory) }
    exit(0)
}

let application = NSApplication.shared
let delegate = MainActor.assumeIsolated { AppDelegate() }
application.delegate = delegate
application.setActivationPolicy(.accessory)
application.run()
