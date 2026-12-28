import Foundation
import AVFoundation
import AudioToolbox
import CoreAudio
import Combine

@MainActor
final class AudioEngineManager: ObservableObject {
    @Published var isEnabled = true { didSet { updateBypass() } }
    @Published var isRunning = false
    @Published var isTwentyBand = false { didSet { rebuildBands() } }
    @Published var selectedPreset = "Flat"
    @Published var selectedCategory = "General"
    @Published var masterGain: Float = 0 { didSet { updatePreamp() } }
    @Published var bass: Float = 0 { didSet { eq.bands[20].gain = bass } }
    @Published var treble: Float = 0 { didSet { eq.bands[21].gain = treble } }
    @Published var balance: Float = 0 { didSet { engine.mainMixerNode.pan = balance } }
    @Published var limiterEnabled = true { didSet { dynamics.bypass = !limiterEnabled } }
    @Published var bands: [EQBand] = EqualizerPreset.frequencies10.map { EQBand(frequency:$0, gain:0) }
    @Published var inputLevel: Float = 0
    @Published var outputLevel: Float = 0
    @Published var spectrum: [Float] = Array(repeating:0,count:48)
    @Published var audioMode = AudioMode.file
    @Published var loadedFileName: String?
    @Published var statusMessage = "Ready"
    @Published var outputDevices: [AudioDeviceInfo] = []
    @Published var inputDevices: [AudioDeviceInfo] = []
    @Published var selectedOutputID: AudioDeviceID?
    @Published var selectedInputID: AudioDeviceID?
    @Published var customPresets: [EqualizerPreset] = []

    let engine = AVAudioEngine()
    private let eq = AVAudioUnitEQ(numberOfBands: 22)
    private let dynamics = AVAudioUnitDynamicsProcessor()
    private let player = AVAudioPlayerNode()
    private var audioFile: AVAudioFile?
    private var spectrumAnalyzer = SpectrumAnalyzer()
    private var isConfigured = false

    enum AudioMode: String, CaseIterable, Identifiable {
        case file = "Audio File"
        case microphone = "Live Input"
        var id: String { rawValue }
    }

    init() {
        engine.attach(eq)
        engine.attach(dynamics)
        engine.attach(player)
        dynamics.threshold = -1
        dynamics.headRoom = 0
        dynamics.expansionRatio = 1
        dynamics.attackTime = 0.001
        dynamics.releaseTime = 0.05
        dynamics.masterGain = 0
        configureBands()
        loadCustomPresets()
        refreshDevices()
        applyPreset(EqualizerPreset.builtIns[0])
    }

    var allPresets: [EqualizerPreset] { EqualizerPreset.builtIns + customPresets }
    var activeFrequencies: [Float] { isTwentyBand ? EqualizerPreset.frequencies20 : EqualizerPreset.frequencies10 }

    func configureBands() {
        for i in 0..<20 {
            let band = eq.bands[i]
            band.filterType = .parametric
            band.frequency = EqualizerPreset.frequencies20[i]
            band.bandwidth = 1.0
            band.gain = 0
            band.bypass = i >= 10
        }
        eq.bands[20].filterType = .lowShelf
        eq.bands[20].frequency = 100
        eq.bands[20].gain = bass
        eq.bands[20].bandwidth = 0.7
        eq.bands[21].filterType = .highShelf
        eq.bands[21].frequency = 8000
        eq.bands[21].gain = treble
        eq.bands[21].bandwidth = 0.7
        eq.globalGain = 0
    }

    func rebuildBands() {
        let freqs = activeFrequencies
        bands = freqs.map { f in
            let nearest = bands.min(by: { abs($0.frequency-f) < abs($1.frequency-f) })
            return EQBand(frequency:f, gain:nearest?.gain ?? 0)
        }
        for i in 0..<20 {
            eq.bands[i].bypass = !isEnabled || i >= freqs.count
            if i < freqs.count {
                eq.bands[i].frequency = freqs[i]
                eq.bands[i].gain = bands[i].gain
            }
        }
        eq.bands[20].bypass = !isEnabled
        eq.bands[21].bypass = !isEnabled
    }

    func setBandGain(_ index: Int, _ value: Float) {
        guard bands.indices.contains(index) else { return }
        bands[index].gain = value
        if index < 20 { eq.bands[index].gain = value }
    }

    func setBandFrequency(_ index: Int, _ value: Float) {
        guard bands.indices.contains(index) else { return }
        bands[index].frequency = value
        eq.bands[index].frequency = value
    }

    func setBandQ(_ index: Int, _ value: Float) {
        guard bands.indices.contains(index) else { return }
        bands[index].bandwidth = value
        eq.bands[index].bandwidth = value
    }

    func applyPreset(_ preset: EqualizerPreset) {
        selectedPreset = preset.name
        selectedCategory = preset.category
        masterGain = preset.preamp
        let freqs = activeFrequencies
        bands = freqs.enumerated().map { i, f in
            EQBand(frequency:f, gain: i < preset.gains.count ? preset.gains[i] : 0)
        }
        for i in 0..<20 {
            eq.bands[i].frequency = i < freqs.count ? freqs[i] : EqualizerPreset.frequencies20[i]
            eq.bands[i].gain = i < bands.count ? bands[i].gain : 0
            eq.bands[i].bypass = !isEnabled || i >= freqs.count
        }
        updatePreamp()
    }

    func updateBypass() {
        for i in 0..<20 { eq.bands[i].bypass = !isEnabled || i >= activeFrequencies.count }
        eq.bypass = !isEnabled
    }

    func updatePreamp() { eq.globalGain = max(-12, min(12, masterGain)) }

    func start() {
        do {
            try configureGraph()
            if !engine.isRunning { try engine.start() }
            if audioMode == .file, let file = audioFile {
                player.stop()
                player.scheduleFile(file, at:nil)
                player.play()
            }
            isRunning = true
            statusMessage = audioMode == .file ? "Playing through SONORA" : "Live input monitoring"
        } catch {
            statusMessage = "Audio error: \(error.localizedDescription)"
            isRunning = false
        }
    }

    func stop() {
        player.stop()
        engine.stop()
        isRunning = false
        statusMessage = "Stopped"
    }

    func configureGraph() throws {
        engine.stop()
        engine.disconnectNodeOutput(eq)
        engine.disconnectNodeInput(eq)
        let format = engine.outputNode.inputFormat(forBus: 0)
        if audioMode == .file {
            engine.disconnectNodeOutput(player)
            engine.connect(player, to:eq, format: audioFile?.processingFormat)
            engine.connect(eq, to:dynamics, format: audioFile?.processingFormat)
            engine.connect(dynamics, to:engine.mainMixerNode, format: audioFile?.processingFormat)
        } else {
            let input = engine.inputNode
            let inputFormat = input.outputFormat(forBus: 0)
            guard inputFormat.channelCount > 0 else {
                throw NSError(domain:"SONORA", code:1, userInfo:[NSLocalizedDescriptionKey:"No available microphone input."])
            }
            engine.connect(input, to:eq, format:inputFormat)
            engine.connect(eq, to:dynamics, format:inputFormat)
            engine.connect(dynamics, to:engine.mainMixerNode, format:inputFormat)
        }
        engine.mainMixerNode.outputVolume = 1
        installAnalyzerTap()
        isConfigured = true
        _ = format
    }

    func installAnalyzerTap() {
        let node = engine.mainMixerNode
        node.removeTap(onBus:0)
        let format = node.outputFormat(forBus:0)
        guard format.sampleRate > 0 else { return }
        node.installTap(onBus:0, bufferSize:1024, format:format) { [weak self] buffer, _ in
            guard let channel = buffer.floatChannelData?[0] else { return }
            let count = Int(buffer.frameLength)
            let values = self?.spectrumAnalyzer.analyze(channel, count:count) ?? []
            let rms = count > 0 ? sqrt((0..<count).reduce(Float(0)) { $0 + channel[$1] * channel[$1] } / Float(count)) : 0
            Task { @MainActor in
                self?.spectrum = values
                self?.outputLevel = min(1, rms * 2.5)
                if self?.audioMode == .microphone { self?.inputLevel = min(1, rms * 2.5) }
            }
        }
    }

    func loadAudioFile(_ url: URL) {
        do {
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            let file = try AVAudioFile(forReading:url)
            audioFile = file
            loadedFileName = url.lastPathComponent
            audioMode = .file
            statusMessage = "Loaded \(url.lastPathComponent)"
            if isRunning { start() }
        } catch {
            statusMessage = "Couldn't open file: \(error.localizedDescription)"
        }
    }

    func setMode(_ mode: AudioMode) {
        audioMode = mode
        if isRunning { start() }
    }

    func refreshDevices() {
        let devices = AudioDeviceInfo.allDevices()
        outputDevices = devices.filter(\.hasOutput)
        inputDevices = devices.filter(\.hasInput)
        selectedOutputID = AudioDeviceInfo.defaultOutputID()
        selectedInputID = AudioDeviceInfo.defaultInputID()
    }

    func setOutputDevice(_ id: AudioDeviceID) {
        guard let unit = engine.outputNode.audioUnit else { return }
        var device = id
        let result = AudioUnitSetProperty(unit, kAudioOutputUnitProperty_CurrentDevice,
                                          kAudioUnitScope_Global, 0, &device,
                                          UInt32(MemoryLayout<AudioDeviceID>.size))
        if result == noErr {
            selectedOutputID = id
            statusMessage = "Output device changed"
            if isRunning { start() }
        } else {
            statusMessage = "This output device couldn't be selected by the current audio engine."
        }
    }

    func setInputDevice(_ id: AudioDeviceID) {
        guard let unit = engine.inputNode.audioUnit else { return }
        var device = id
        let result = AudioUnitSetProperty(unit, kAudioOutputUnitProperty_CurrentDevice,
                                          kAudioUnitScope_Global, 1, &device,
                                          UInt32(MemoryLayout<AudioDeviceID>.size))
        if result == noErr {
            selectedInputID = id
            statusMessage = "Input device changed"
            if isRunning { start() }
        } else {
            statusMessage = "This input device couldn't be selected by the current audio engine."
        }
    }

    func loadCustomPresets() {
        guard let data = UserDefaults.standard.data(forKey:"sonora.customPresets"),
              let decoded = try? JSONDecoder().decode([EqualizerPreset].self, from:data) else { return }
        customPresets = decoded
    }

    func saveCurrentPreset(name: String, category: String) {
        let preset = EqualizerPreset(id:UUID().uuidString, name:name, category:category,
                                     description:"User-created SONORA preset.",
                                     gains:bands.map(\.gain), preamp:masterGain, isBuiltIn:false)
        customPresets.removeAll { $0.name.localizedCaseInsensitiveCompare(name) == .orderedSame }
        customPresets.append(preset)
        if let data = try? JSONEncoder().encode(customPresets) {
            UserDefaults.standard.set(data, forKey:"sonora.customPresets")
        }
    }

    func deletePreset(_ preset: EqualizerPreset) {
        customPresets.removeAll { $0.id == preset.id }
        if let data = try? JSONEncoder().encode(customPresets) {
            UserDefaults.standard.set(data, forKey:"sonora.customPresets")
        }
    }

    func exportPresets() -> URL? {
        guard let data = try? JSONEncoder().encode(allPresets) else { return nil }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("SONORA-Presets.json")
        try? data.write(to:url)
        return url
    }

    func importPresets(from url: URL) {
        do {
            let data = try Data(contentsOf:url)
            let imported = try JSONDecoder().decode([EqualizerPreset].self, from:data)
            customPresets.append(contentsOf:imported.filter { !$0.isBuiltIn })
            statusMessage = "Imported \(imported.count) preset(s)"
        } catch { statusMessage = "Preset import failed: \(error.localizedDescription)" }
    }
}
