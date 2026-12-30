import SwiftUI

struct Panel: View {
    @ObservedObject var model: Model

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            if !model.error.isEmpty {
                Text(model.error).font(.callout).foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Divider()
            saver
            if model.dockerRunning && model.onBattery { docker }
            Divider()
            check
            Divider()
            footer
        }
        .padding(14)
        .frame(width: 300)
    }

    private var header: some View {
        row(icon: model.symbol, tint: tint, title: "MacDroid \(model.title.lowercasedFirst)", detail: model.detail) {
            if model.isBusy { ProgressView().controlSize(.small) }
            Toggle("MacDroid", isOn: Binding(get: { model.isOn }, set: model.setOn))
                .disabled(model.isBusy || model.phase == .notInstalled)
        }
        .font(.headline)
    }

    private var saver: some View {
        row(icon: "battery.50percent", tint: model.saver ? .green : .secondary,
            title: "Battery saver", detail: model.saverDetail) {
            Toggle("Battery saver", isOn: Binding(get: { model.saver }, set: model.setSaver))
                .disabled(!model.saverSupported || model.phase == .notInstalled)
        }
    }

    private var docker: some View {
        row(icon: "shippingbox", tint: .orange, title: "Docker is running",
            detail: "Quitting it saves battery. Its containers stop too.") {
            Button(model.quittingDocker ? "Quitting…" : "Quit", action: model.quitDocker)
                .disabled(model.quittingDocker)
        }
    }

    private var check: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Button(model.checking ? "Checking…" : "Check connection", action: model.check)
                    .disabled(model.checking || model.isBusy || !model.isOn)
                Button("Open log", action: model.openLog)
                Spacer()
            }
            if !model.exitIP.isEmpty {
                Text("Exit IP \(model.exitIP)").font(.caption).foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }
            if !model.checkOutput.isEmpty {
                Text(model.checkOutput).font(.caption).textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var footer: some View {
        HStack {
            Toggle("Open at login", isOn: Binding(get: { model.opensAtLogin }, set: model.setOpensAtLogin))
                .toggleStyle(.checkbox)
            Spacer()
            Button("Quit app") { NSApp.terminate(nil) }
                .help("Closes this menu. The connection stays as it is.")
        }
    }

    private var tint: Color {
        switch model.phase {
        case .on: .green
        case .problem, .notInstalled: .orange
        default: .secondary
        }
    }

    private func row(icon: String, tint: Color, title: String, detail: String,
                     @ViewBuilder control: () -> some View) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).font(.title3).foregroundStyle(tint).frame(width: 26)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                Text(detail).font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 4)
            control().labelsHidden().toggleStyle(.switch)
        }
    }
}

private extension String {
    var lowercasedFirst: String { prefix(1).lowercased() + dropFirst() }
}
