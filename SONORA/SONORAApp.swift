import SwiftUI

@main
struct SONORAApp: App {
    @StateObject private var audio = AudioEngineManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(audio)
                .frame(minWidth: 980, minHeight: 700)
                .preferredColorScheme(.dark)
        }
        .windowStyle(.titleBar)
        .commands {
            CommandGroup(replacing: .newItem) { }
        }

        MenuBarExtra("SONORA", systemImage: "slider.horizontal.3") {
            MenuBarPanel()
                .environmentObject(audio)
        }
        .menuBarExtraStyle(.window)
    }
}

struct MenuBarPanel: View {
    @EnvironmentObject var audio: AudioEngineManager

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("SONORA", systemImage: "waveform")
                    .font(.headline)
                Spacer()
                Circle().fill(audio.isRunning ? .green : .gray).frame(width: 8, height: 8)
            }
            Toggle("Equalizer enabled", isOn: $audio.isEnabled)
            Text(audio.selectedPreset)
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack {
                Button("−") { audio.masterGain = max(-12, audio.masterGain - 1) }
                Text("Output \(audio.masterGain, specifier: "%.1f") dB")
                    .monospacedDigit()
                Button("+") { audio.masterGain = min(12, audio.masterGain + 1) }
            }
            Button("Open SONORA") {
                NSApp.activate(ignoringOtherApps: true)
                NSApp.windows.first?.makeKeyAndOrderFront(nil)
            }
        }
        .padding(14)
        .frame(width: 240)
    }
}
