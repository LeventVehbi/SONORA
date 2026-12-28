import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject var audio: AudioEngineManager
    @State private var selectedTab = "Equalizer"
    @State private var showImporter = false
    @State private var showPresetSaver = false
    @State private var presetName = ""
    @State private var presetCategory = "Custom"
    @State private var searchText = ""
    @State private var showPresetImporter = false
    @State private var showPresetExporter = false

    private let tabs = ["Equalizer", "Presets", "Analyzer", "Devices", "Settings"]

    var body: some View {
        VStack(spacing:0) {
            header
            HStack(spacing:0) {
                sidebar
                Rectangle().fill(Color.white.opacity(0.08)).frame(width:1)
                Group {
                    switch selectedTab {
                    case "Equalizer": equalizerPage
                    case "Presets": presetsPage
                    case "Analyzer": analyzerPage
                    case "Devices": devicesPage
                    default: settingsPage
                    }
                }
                .frame(maxWidth:.infinity,maxHeight:.infinity)
            }
        }
        .background(Color(red:0.075,green:0.085,blue:0.105))
        .preferredColorScheme(.dark)
        .fileImporter(isPresented:$showImporter, allowedContentTypes:[.audio,.mp3,.wav,.mpeg4Audio,.aiff]) { result in
            if case .success(let url) = result { audio.loadAudioFile(url) }
        }
        .fileImporter(isPresented:$showPresetImporter, allowedContentTypes:[.json]) { result in
            if case .success(let url) = result { audio.importPresets(from:url) }
        }
        .alert("Save preset", isPresented:$showPresetSaver) {
            TextField("Preset name", text:$presetName)
            Button("Cancel", role:.cancel) {}
            Button("Save") {
                audio.saveCurrentPreset(name:presetName.isEmpty ? "My Preset" : presetName, category:presetCategory)
                presetName = ""
            }
        } message: { Text("Save your current EQ curve and preamp level.") }
    }

    private var header: some View {
        HStack(spacing:14) {
            ZStack {
                RoundedRectangle(cornerRadius:12).fill(Color(red:0.12,green:0.23,blue:0.25))
                Image(systemName:"waveform").font(.system(size:23,weight:.semibold)).foregroundStyle(Color(red:0.36,green:0.88,blue:0.76))
            }.frame(width:42,height:42)
            VStack(alignment:.leading,spacing:2) {
                Text("SONORA").font(.system(size:18,weight:.bold,design:.rounded)).tracking(2)
                Text("PRECISION AUDIO CONTROL").font(.system(size:9,weight:.medium)).tracking(1.6).foregroundStyle(.secondary)
            }
            Spacer()
            HStack(spacing:7) {
                Circle().fill(audio.isRunning ? Color.green : Color.gray).frame(width:7,height:7)
                Text(audio.statusMessage).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Divider().frame(height:28)
            Button { audio.isEnabled.toggle() } label: {
                Label(audio.isEnabled ? "Enabled" : "Bypassed", systemImage:audio.isEnabled ? "power" : "poweroff")
                    .font(.caption.weight(.semibold))
            }.buttonStyle(.bordered).tint(audio.isEnabled ? .teal : .gray)
        }
        .padding(.horizontal,22).padding(.vertical,15)
        .background(Color.white.opacity(0.035))
    }

    private var sidebar: some View {
        VStack(alignment:.leading,spacing:7) {
            Text("WORKSPACE").font(.system(size:9,weight:.bold)).tracking(1.5).foregroundStyle(.secondary).padding(.horizontal,12).padding(.top,15).padding(.bottom,5)
            ForEach(tabs,id:\.self) { tab in
                Button { selectedTab = tab } label: {
                    HStack(spacing:12) {
                        Image(systemName:icon(for:tab)).frame(width:18)
                        Text(tab)
                        Spacer()
                        if tab == "Analyzer" { Circle().fill(Color.teal).frame(width:5,height:5) }
                    }
                    .font(.system(size:13,weight:selectedTab == tab ? .semibold : .regular))
                    .foregroundStyle(selectedTab == tab ? .white : Color.white.opacity(0.65))
                    .padding(.horizontal,12).padding(.vertical,10)
                    .background(selectedTab == tab ? Color.teal.opacity(0.18) : .clear, in:RoundedRectangle(cornerRadius:8))
                }.buttonStyle(.plain)
            }
            Spacer()
            VStack(alignment:.leading,spacing:8) {
                Text("AUDIO SOURCE").font(.system(size:9,weight:.bold)).tracking(1.2).foregroundStyle(.secondary)
                Picker("Source",selection:Binding(get:{audio.audioMode},set:{audio.setMode($0)})) {
                    ForEach(AudioEngineManager.AudioMode.allCases) { mode in Text(mode.rawValue).tag(mode) }
                }.labelsHidden().pickerStyle(.menu).frame(maxWidth:.infinity,alignment:.leading)
                Button { showImporter = true } label: {
                    Label("Choose audio file",systemImage:"folder").font(.caption)
                }.buttonStyle(.bordered).frame(maxWidth:.infinity)
                if let name = audio.loadedFileName {
                    Text(name).font(.system(size:10)).foregroundStyle(.secondary).lineLimit(2)
                }
                HStack {
                    Button { audio.start() } label: { Image(systemName:"play.fill") }.help("Start")
                    Button { audio.stop() } label: { Image(systemName:"stop.fill") }.help("Stop")
                    Spacer()
                    Text(audio.isRunning ? "LIVE" : "IDLE").font(.system(size:9,weight:.bold,design:.monospaced)).foregroundStyle(audio.isRunning ? .green : .secondary)
                }.buttonStyle(.bordered)
            }
            .padding(12).background(Color.white.opacity(0.035),in:RoundedRectangle(cornerRadius:10))
            Text("SONORA 1.0 • APPLE SILICON").font(.system(size:8,weight:.medium)).tracking(0.8).foregroundStyle(.tertiary).padding(.horizontal,4).padding(.bottom,12)
        }
        .padding(.horizontal,12).frame(width:205).background(Color.black.opacity(0.12))
    }

    private var equalizerPage: some View {
        VStack(alignment:.leading,spacing:18) {
            pageTitle("Equalizer","Shape your sound with precision.")
            HStack {
                HStack(spacing:8) {
                    Text("GRAPHIC EQ").font(.system(size:10,weight:.bold)).tracking(1.2).foregroundStyle(.secondary)
                    Picker("Bands",selection:$audio.isTwentyBand) {
                        Text("10 bands").tag(false)
                        Text("20 bands").tag(true)
                    }.pickerStyle(.segmented).frame(width:180)
                }
                Spacer()
                Button { audio.applyPreset(EqualizerPreset.builtIns[0]) } label: { Label("Reset",systemImage:"arrow.counterclockwise") }.buttonStyle(.bordered)
                Button { showPresetSaver = true } label: { Label("Save preset",systemImage:"plus") }.buttonStyle(.borderedProminent).tint(.teal)
            }
            EQCurveView(bands:audio.bands)
                .frame(height:160)
                .padding(12).background(Color.black.opacity(0.22),in:RoundedRectangle(cornerRadius:12))
            HStack(alignment:.bottom,spacing:0) {
                ForEach(Array(audio.bands.enumerated()),id:\.offset) { index, band in
                    VStack(spacing:8) {
                        Text(band.gain == 0 ? "0" : String(format:"%+.1f",band.gain))
                            .font(.system(size:10,weight:.medium,design:.monospaced))
                            .foregroundStyle(band.gain == 0 ? .secondary : .teal)
                            .frame(height:14)
                        Slider(value:Binding(get:{audio.bands[index].gain},set:{audio.setBandGain(index,$0)}),in:-12...12,step:0.5)
                            .rotationEffect(.degrees(-90))
                            .frame(width:112,height:22)
                            .tint(.teal)
                        VStack(spacing:2) {
                            Text(freqLabel(band.frequency)).font(.system(size:9,weight:.semibold,design:.rounded)).lineLimit(1).minimumScaleFactor(0.65)
                            Text("Hz").font(.system(size:8)).foregroundStyle(.tertiary)
                        }.frame(height:25)
                    }
                    .frame(maxWidth:.infinity)
                }
            }
            .frame(height:180)
            VStack(spacing:10) {
                HStack {
                    Text("PREAMP / OUTPUT").font(.system(size:10,weight:.bold)).tracking(1.2).foregroundStyle(.secondary)
                    Spacer()
                    Text(String(format:"%+.1f dB",audio.masterGain)).font(.system(.caption,design:.monospaced)).foregroundStyle(.teal)
                }
                Slider(value:$audio.masterGain,in:-12...12,step:0.5).tint(.teal)
                HStack { Text("−12 dB"); Spacer(); Text("0 dB"); Spacer(); Text("+12 dB") }.font(.system(size:9,design:.monospaced)).foregroundStyle(.tertiary)
            }
            .padding(14).background(Color.white.opacity(0.035),in:RoundedRectangle(cornerRadius:10))
            DisclosureGroup("Advanced filter controls — frequency and Q") {
                VStack(spacing:10) {
                    ForEach(Array(audio.bands.enumerated()),id:\.offset) { index, band in
                        VStack(alignment:.leading,spacing:5) {
                            HStack {
                                Text(freqLabel(band.frequency) + " Hz").font(.caption.weight(.semibold))
                                Spacer()
                                Text(String(format:"Gain %+.1f dB  •  Q %.2f",band.gain,band.bandwidth))
                                    .font(.system(size:10,design:.monospaced)).foregroundStyle(.secondary)
                            }
                            HStack {
                                Text("Frequency").font(.system(size:9)).foregroundStyle(.secondary)
                                Slider(value:Binding(get:{audio.bands[index].frequency},set:{audio.setBandFrequency(index,$0)}),in:20...20000).tint(.teal)
                                Text("Q").font(.system(size:9)).foregroundStyle(.secondary)
                                Slider(value:Binding(get:{audio.bands[index].bandwidth},set:{audio.setBandQ(index,$0)}),in:0.1...5).tint(.teal).frame(width:100)
                            }
                        }
                    }
                }.padding(.top,8)
            }
            VStack(alignment:.leading,spacing:12) {
                Text("TONE & STEREO").font(.system(size:10,weight:.bold)).tracking(1.2).foregroundStyle(.secondary)
                HStack {
                    VStack(alignment:.leading) { Text("Bass").font(.caption); Slider(value:$audio.bass,in:-12...12).tint(.teal); Text(String(format:"%+.1f dB",audio.bass)).font(.system(size:10,design:.monospaced)).foregroundStyle(.secondary) }
                    VStack(alignment:.leading) { Text("Treble").font(.caption); Slider(value:$audio.treble,in:-12...12).tint(.teal); Text(String(format:"%+.1f dB",audio.treble)).font(.system(size:10,design:.monospaced)).foregroundStyle(.secondary) }
                    VStack(alignment:.leading) { Text("Balance").font(.caption); Slider(value:$audio.balance,in:-1...1).tint(.teal); Text(audio.balance == 0 ? "Center" : (audio.balance < 0 ? "Left" : "Right")).font(.system(size:10,design:.monospaced)).foregroundStyle(.secondary) }
                }
                Toggle("Output safety limiter",isOn:$audio.limiterEnabled)
            }.padding(14).background(Color.white.opacity(0.035),in:RoundedRectangle(cornerRadius:10))
            Spacer(minLength:0)
        }.padding(24)
    }

    private var presetsPage: some View {
        VStack(alignment:.leading,spacing:16) {
            pageTitle("Preset Library","Find a starting point, then make it yours.")
            HStack {
                Image(systemName:"magnifyingglass").foregroundStyle(.secondary)
                TextField("Search presets",text:$searchText).textFieldStyle(.plain)
                Spacer()
                Button { showPresetImporter = true } label:{Label("Import",systemImage:"square.and.arrow.down")}.buttonStyle(.bordered)
                Button {
                    if let url = audio.exportPresets() { NSWorkspace.shared.activateFileViewerSelecting([url]) }
                } label:{Label("Export",systemImage:"square.and.arrow.up")}.buttonStyle(.bordered)
            }.padding(10).background(Color.white.opacity(0.05),in:RoundedRectangle(cornerRadius:9))
            ScrollView {
                LazyVStack(alignment:.leading,spacing:18) {
                    let categories = Array(Set(audio.allPresets.map(\.category))).sorted()
                    ForEach(categories,id:\.self) { category in
                        let matches = audio.allPresets.filter { $0.category == category && (searchText.isEmpty || $0.name.localizedCaseInsensitiveContains(searchText) || $0.description.localizedCaseInsensitiveContains(searchText)) }
                        if !matches.isEmpty {
                            VStack(alignment:.leading,spacing:9) {
                                Text(category.uppercased()).font(.system(size:10,weight:.bold)).tracking(1.3).foregroundStyle(.secondary)
                                LazyVGrid(columns:[GridItem(.adaptive(minimum:190),spacing:10)],spacing:10) {
                                    ForEach(matches) { preset in
                                        Button { audio.applyPreset(preset); selectedTab = "Equalizer" } label: {
                                            VStack(alignment:.leading,spacing:7) {
                                                HStack {
                                                    Text(preset.name).font(.system(size:13,weight:.semibold))
                                                    Spacer()
                                                    if audio.selectedPreset == preset.name { Image(systemName:"checkmark.circle.fill").foregroundStyle(.teal) }
                                                }
                                                Text(preset.description).font(.system(size:10)).foregroundStyle(.secondary).lineLimit(2).multilineTextAlignment(.leading)
                                                MiniCurve(gains:preset.gains).frame(height:27)
                                            }.padding(12).frame(maxWidth:.infinity,alignment:.leading)
                                                .background(audio.selectedPreset == preset.name ? Color.teal.opacity(0.12) : Color.white.opacity(0.045),in:RoundedRectangle(cornerRadius:9))
                                                .overlay(RoundedRectangle(cornerRadius:9).stroke(audio.selectedPreset == preset.name ? Color.teal.opacity(0.4) : Color.white.opacity(0.06),lineWidth:1))
                                        }.buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            Spacer(minLength:0)
        }.padding(24)
    }

    private var analyzerPage: some View {
        VStack(alignment:.leading,spacing:18) {
            pageTitle("Spectrum Analyzer","A live view of the signal passing through SONORA.")
            HStack(spacing:8) {
                meterCard("OUTPUT LEVEL",value:audio.outputLevel)
                meterCard("INPUT LEVEL",value:audio.inputLevel)
            }
            VStack(alignment:.leading,spacing:12) {
                HStack {
                    Text("REAL-TIME SPECTRUM").font(.system(size:10,weight:.bold)).tracking(1.2).foregroundStyle(.secondary)
                    Spacer()
                    Text("48 BANDS • FFT").font(.system(size:9,design:.monospaced)).foregroundStyle(.tertiary)
                }
                SpectrumBars(values:audio.spectrum).frame(height:270)
                HStack { Text("20 Hz"); Spacer(); Text("200 Hz"); Spacer(); Text("2 kHz"); Spacer(); Text("20 kHz") }.font(.system(size:9,design:.monospaced)).foregroundStyle(.tertiary)
            }.padding(16).background(Color.black.opacity(0.22),in:RoundedRectangle(cornerRadius:12))
            Text("The analyzer displays the signal after SONORA's EQ stage. The spectrum is a visual aid, not a calibrated measurement instrument.")
                .font(.caption).foregroundStyle(.secondary)
            Spacer()
        }.padding(24)
    }

    private var devicesPage: some View {
        VStack(alignment:.leading,spacing:18) {
            pageTitle("Audio Devices","Choose the hardware SONORA should use.")
            deviceSection("OUTPUT DEVICE",devices:audio.outputDevices,selection:audio.selectedOutputID,action:audio.setOutputDevice)
            deviceSection("INPUT DEVICE",devices:audio.inputDevices,selection:audio.selectedInputID,action:audio.setInputDevice)
            HStack {
                Image(systemName:"info.circle").foregroundStyle(.teal)
                Text("Device selection uses Core Audio. Some aggregate, Bluetooth or exclusive-mode devices may require stopping and restarting the engine.")
                    .font(.caption).foregroundStyle(.secondary)
            }.padding(12).background(Color.white.opacity(0.04),in:RoundedRectangle(cornerRadius:8))
            Button { audio.refreshDevices() } label:{Label("Refresh devices",systemImage:"arrow.clockwise")}.buttonStyle(.bordered)
            Spacer()
        }.padding(24)
    }

    private var settingsPage: some View {
        VStack(alignment:.leading,spacing:18) {
            pageTitle("Settings","Control how SONORA behaves.")
            GroupBox("Audio engine") {
                VStack(alignment:.leading,spacing:12) {
                    LabeledContent("Processing",value:"AVAudioEngine + AVAudioUnitEQ")
                    LabeledContent("Platform",value:"Native macOS / Apple Silicon")
                    LabeledContent("Routing",value:"Driver-free app and input processing")
                    Toggle("Enable equalizer",isOn:$audio.isEnabled)
                }.padding(.vertical,6)
            }
            GroupBox("Preset management") {
                VStack(alignment:.leading,spacing:10) {
                    Text("Your custom presets are stored locally on this Mac.")
                    HStack {
                        Button { showPresetSaver = true } label:{Label("Save current settings",systemImage:"square.and.arrow.down")}
                        Button { showPresetImporter = true } label:{Label("Import JSON",systemImage:"square.and.arrow.down.on.square")}
                    }
                }.padding(.vertical,5)
            }
            GroupBox("About SONORA") {
                VStack(alignment:.leading,spacing:6) {
                    Text("SONORA 1.0").font(.headline)
                    Text("Precision Audio Control for macOS").foregroundStyle(.secondary)
                    Text("Designed for Apple Silicon Macs. Audio processing runs locally.")
                        .font(.caption).foregroundStyle(.secondary)
                }.padding(.vertical,5)
            }
            Spacer()
        }.padding(24)
    }

    private func deviceSection(_ title:String,devices:[AudioDeviceInfo],selection:AudioDeviceID?,action:@escaping(AudioDeviceID)->Void) -> some View {
        VStack(alignment:.leading,spacing:9) {
            Text(title).font(.system(size:10,weight:.bold)).tracking(1.2).foregroundStyle(.secondary)
            Picker(title,selection:Binding(get:{selection ?? 0},set:{action($0)})) {
                ForEach(devices) { device in Text(device.name).tag(device.id) }
            }.labelsHidden().frame(maxWidth:.infinity,alignment:.leading)
        }.padding(14).background(Color.white.opacity(0.04),in:RoundedRectangle(cornerRadius:9))
    }

    private func meterCard(_ title:String,value:Float) -> some View {
        VStack(alignment:.leading,spacing:8) {
            Text(title).font(.system(size:9,weight:.bold)).tracking(1.1).foregroundStyle(.secondary)
            GeometryReader { proxy in
                ZStack(alignment:.leading) {
                    Capsule().fill(Color.white.opacity(0.08))
                    Capsule().fill(LinearGradient(colors:[.teal,.green,.yellow],startPoint:.leading,endPoint:.trailing)).frame(width:proxy.size.width * CGFloat(value))
                }
            }.frame(height:8)
            Text(String(format:"%.0f%%",value*100)).font(.system(.caption,design:.monospaced))
        }.padding(14).frame(maxWidth:.infinity,alignment:.leading).background(Color.white.opacity(0.04),in:RoundedRectangle(cornerRadius:9))
    }

    private func pageTitle(_ title:String,_ subtitle:String) -> some View {
        VStack(alignment:.leading,spacing:5) {
            Text(title).font(.system(size:25,weight:.bold,design:.rounded))
            Text(subtitle).font(.system(size:12)).foregroundStyle(.secondary)
        }.padding(.bottom,3)
    }
    private func icon(for tab:String) -> String {
        switch tab {
        case "Equalizer": return "slider.vertical.3"
        case "Presets": return "square.grid.2x2"
        case "Analyzer": return "waveform.path"
        case "Devices": return "hifispeaker"
        default: return "gearshape"
        }
    }
    private func freqLabel(_ f:Float) -> String {
        if f >= 1000 { return f.truncatingRemainder(dividingBy:1000) == 0 ? "\(Int(f/1000))k" : String(format:"%.1fk",f/1000) }
        return "\(Int(f))"
    }
}

struct EQCurveView: View {
    let bands:[EQBand]
    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width, h = proxy.size.height
            ZStack {
                ForEach(0..<5,id:\.self) { i in
                    Path { p in
                        let y = h * CGFloat(i)/4
                        p.move(to:CGPoint(x:0,y:y)); p.addLine(to:CGPoint(x:w,y:y))
                    }.stroke(Color.white.opacity(i == 2 ? 0.18 : 0.07),style:StrokeStyle(lineWidth:1,dash:[3,4]))
                }
                Path { path in
                    guard !bands.isEmpty else { return }
                    for i in bands.indices {
                        let x = CGFloat(i)/CGFloat(max(1,bands.count-1))*w
                        let y = h/2 - CGFloat(bands[i].gain/12)*(h/2-8)
                        if i == 0 { path.move(to:CGPoint(x:x,y:y)) }
                        else { path.addLine(to:CGPoint(x:x,y:y)) }
                    }
                }.stroke(Color.teal,lineWidth:2.5)
                ForEach(Array(bands.enumerated()),id:\.offset) { i,b in
                    Circle().fill(Color(red:0.42,green:0.92,blue:0.81)).frame(width:7,height:7)
                        .position(x:CGFloat(i)/CGFloat(max(1,bands.count-1))*w,y:h/2-CGFloat(b.gain/12)*(h/2-8))
                }
            }
        }
    }
}

struct MiniCurve: View {
    let gains:[Float]
    var body: some View {
        GeometryReader { p in
            Path { path in
                for i in gains.indices {
                    let point = CGPoint(x:CGFloat(i)/CGFloat(max(1,gains.count-1))*p.size.width,
                                        y:p.size.height/2-CGFloat(gains[i]/12)*(p.size.height/2-2))
                    if i == 0 { path.move(to:point) } else { path.addLine(to:point) }
                }
            }.stroke(Color.teal,lineWidth:1.8)
        }
    }
}

struct SpectrumBars: View {
    let values:[Float]
    var body: some View {
        GeometryReader { proxy in
            HStack(alignment:.bottom,spacing:2) {
                ForEach(Array(values.enumerated()),id:\.offset) { _, value in
                    RoundedRectangle(cornerRadius:2)
                        .fill(LinearGradient(colors:[Color.teal,Color.green.opacity(0.8)],startPoint:.bottom,endPoint:.top))
                        .frame(maxWidth:.infinity)
                        .frame(height:max(3,proxy.size.height*CGFloat(value)))
                }
            }
        }
    }
}
