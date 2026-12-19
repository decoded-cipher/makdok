import AppKit
import MakdokCore

// `Makdok --print 10` prints readings for 10 seconds instead of opening the
// tray, so they can be checked from inside the app's own sandbox.
if let flag = CommandLine.arguments.firstIndex(of: "--print") {
    let seconds = CommandLine.arguments.dropFirst(flag + 1).first.flatMap(Double.init) ?? 10
    let monitor = Monitor(interval: 1) { text in
        print(Date().formatted(date: .omitted, time: .standard),
              "up \(text.upload) down \(text.download) cpu \(text.cpu) mem \(text.memory) ssd \(text.disk) tem \(text.temperature)")
        fflush(stdout)
    }
    monitor.start()
    RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds))
    exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
