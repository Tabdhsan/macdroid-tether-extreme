import AppKit
import IOKit.ps
import ServiceManagement

/// Everything the panel shows. All real work is done by the installed macdroid.sh;
/// this only runs its no-sudo commands and reads `macdroid.sh info`.
@MainActor
final class Model: ObservableObject {
    enum Phase { case notInstalled, off, starting, stopping, on, problem }

    static let script = "/Library/PrivilegedHelperTools/macdroid/macdroid.sh"
    static let docker = "/Applications/Docker.app/Contents/Resources/bin/docker"
    static let log = "/tmp/macdroid.log"

    @Published var phase = Phase.off
    @Published var phone = ""
    @Published var latency = ""
    @Published var exitIP = ""
    @Published var problem = ""
    @Published var error = ""
    @Published var saver = false
    @Published var saverActive = false
    @Published var saverSupported = true     // false: the installed script predates it
    @Published var dockerRunning = false
    @Published var quittingDocker = false
    @Published var onBattery = false
    @Published var lowPower = false
    @Published var checking = false
    @Published var checkOutput = ""
    @Published var opensAtLogin = false

    private var tunnelWasUp = false
    private var refreshing = false
    private var acting = false               // a start or stop of ours is running
    private var changes = 0                  // bumped by every user action
    private var panelOpen = false
    private var tick = 0

    init(live: Bool) {
        guard live else { return }
        let center = NotificationCenter.default
        center.addObserver(forName: NSWindow.didBecomeKeyNotification, object: nil, queue: .main) { _ in
            Task { @MainActor in self.panelOpen = true; self.refresh() }
        }
        center.addObserver(forName: NSWindow.didResignKeyNotification, object: nil, queue: .main) { _ in
            Task { @MainActor in self.panelOpen = false }
        }
        center.addObserver(forName: .NSProcessInfoPowerStateDidChange, object: nil, queue: .main) { _ in
            Task { @MainActor in self.refresh() }
        }
        // Closed, this only looks for the tunnel interface: no processes, no network.
        let timer = Timer(timeInterval: 5, repeats: true) { _ in
            Task { @MainActor in self.poll() }
        }
        timer.tolerance = 2
        RunLoop.main.add(timer, forMode: .common)
        refresh()
    }

    // MARK: display

    var isBusy: Bool { phase == .starting || phase == .stopping }
    var isOn: Bool { phase == .on || phase == .problem || phase == .starting }

    var symbol: String {
        switch phase {
        case .on: "iphone.gen3.radiowaves.left.and.right"
        case .problem, .notInstalled: "exclamationmark.triangle"
        default: "iphone.gen3"
        }
    }

    var title: String {
        switch phase {
        case .notInstalled: "Not installed"
        case .off: "Off"
        case .starting: "Turning on…"
        case .stopping: "Turning off…"
        case .on: "On"
        case .problem: "No internet"
        }
    }

    var detail: String {
        switch phase {
        case .notInstalled: return "Run sudo ./macdroid.sh install first."
        case .off: return "This Mac is on its normal network."
        case .starting: return "Connecting through the phone."
        case .stopping: return "Going back to the normal network."
        case .problem: return problem
        case .on:
            let name = phone == "iphone" ? "iPhone" : phone == "android" ? "Android" : "Phone"
            return latency.isEmpty ? name : "\(name), \(latency) ms"
        }
    }

    var saverDetail: String {
        if !saverSupported { return "Run sudo ./macdroid.sh install again to add this." }
        if lowPower { return saverActive ? "Goes back to normal when you disconnect." : "Set in System Settings, not by MacDroid." }
        if saver, saverActive, !onBattery { return "Starts when you unplug the charger." }
        return "Saves power while on battery."
    }

    // MARK: refresh

    private func poll() {
        tick += 1
        let up = Self.tunnelUp()
        if !isBusy, up != tunnelWasUp || (panelOpen && tick % 2 == 0) { refresh() }
    }

    func refresh() {
        opensAtLogin = SMAppService.mainApp.status == .enabled
        onBattery = IOPSGetProvidingPowerSourceType(nil)?.takeUnretainedValue() as String? == kIOPSBatteryPowerValue
        lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        guard FileManager.default.isExecutableFile(atPath: Self.script) else { phase = .notInstalled; return }
        guard !refreshing else { return }
        refreshing = true
        let started = changes
        Task {
            let out = await Self.run(Self.script, ["info"]).output
            refreshing = false
            // a switch was flipped while this ran, so the answer may be stale
            guard started == changes else { refresh(); return }
            apply(info: out)
        }
    }

    func apply(info: String) {
        var v: [String: String] = [:]
        for line in info.split(separator: "\n") {
            let kv = line.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
            if kv.count == 2 { v[String(kv[0])] = String(kv[1]) }
        }
        tunnelWasUp = Self.tunnelUp()
        saverSupported = v["state"] != nil
        saver = v["saver"] == "on"
        saverActive = v["saver_active"] == "yes"
        dockerRunning = v["docker"] == "yes"
        phone = v["phone"] ?? ""
        latency = v["latency_ms"] ?? ""
        exitIP = v["exit_ip"] ?? ""
        problem = v["problem"] ?? ""
        guard !acting else { return }            // our own start/stop decides the phase
        switch v["state"] {
        case "on": phase = problem.isEmpty ? .on : .problem
        case "starting": phase = .starting
        case "off": phase = .off
        default: phase = tunnelWasUp ? .on : .off     // older script without `info`
        }
        if phase == .starting {
            Task { try? await Task.sleep(for: .seconds(2)); refresh() }
        }
    }

    // MARK: actions

    func setOn(_ on: Bool) {
        guard !isBusy else { return }
        acting = true
        phase = on ? .starting : .stopping
        error = ""; checkOutput = ""
        changes += 1
        Task {
            let r = await Self.run(Self.script, [on ? "start" : "stop"])
            if r.status != 0 { error = r.lastLine }
            phase = Self.tunnelUp() ? .on : .off
            acting = false
            changes += 1
            refresh()
        }
    }

    func setSaver(_ on: Bool) {
        saver = on
        changes += 1
        Task {
            let r = await Self.run(Self.script, ["saver", on ? "on" : "off"])
            error = r.status == 0 ? "" : r.lastLine
            changes += 1
            refresh()
            // the running job picks the change up within a few seconds
            try? await Task.sleep(for: .seconds(7)); refresh()
        }
    }

    func quitDocker() {
        quittingDocker = true
        Task {
            let r = await Self.run(Self.docker, ["desktop", "stop"])
            error = r.status == 0 ? "" : "Docker didn't quit. \(r.lastLine)"
            quittingDocker = false
            refresh()
        }
    }

    func check() {
        checking = true
        Task {
            checkOutput = await Self.run(Self.script, ["check"]).output
                .split(separator: "\n").filter { $0.contains("✓") || $0.contains("✗") }
                .map { $0.trimmingCharacters(in: .whitespaces) }.joined(separator: "\n")
            if checkOutput.isEmpty { checkOutput = "The check gave no answer." }
            checking = false
        }
    }

    func setOpensAtLogin(_ on: Bool) {
        do { on ? try SMAppService.mainApp.register() : try SMAppService.mainApp.unregister() }
        catch { self.error = error.localizedDescription }
        opensAtLogin = SMAppService.mainApp.status == .enabled
    }

    func openLog() { NSWorkspace.shared.open(URL(fileURLWithPath: Self.log)) }

    // MARK: system

    nonisolated static func tunnelUp() -> Bool { if_nametoindex("utun225") != 0 }

    struct Result {
        var status: Int32
        var output: String
        var lastLine: String { output.split(separator: "\n").last.map(String.init) ?? "No output." }
    }

    /// Output goes to a file, not a pipe: adb may leave a server running that
    /// would hold a pipe open forever.
    nonisolated static func run(_ tool: String, _ args: [String]) async -> Result {
        await withCheckedContinuation { done in
            let file = FileManager.default.temporaryDirectory.appendingPathComponent("macdroid-\(UUID().uuidString)")
            FileManager.default.createFile(atPath: file.path, contents: nil)
            let p = Process()
            p.executableURL = URL(fileURLWithPath: tool)
            p.arguments = args
            p.standardInput = FileHandle.nullDevice
            if let h = try? FileHandle(forWritingTo: file) { p.standardOutput = h; p.standardError = h }
            p.terminationHandler = { p in
                let out = (try? String(contentsOf: file, encoding: .utf8)) ?? ""
                try? FileManager.default.removeItem(at: file)
                done.resume(returning: Result(status: p.terminationStatus, output: out))
            }
            do { try p.run() } catch {
                p.terminationHandler = nil
                try? FileManager.default.removeItem(at: file)
                done.resume(returning: Result(status: -1, output: error.localizedDescription))
                return
            }
            DispatchQueue.global().asyncAfter(deadline: .now() + 90) { if p.isRunning { p.terminate() } }
        }
    }
}
