import Foundation
import CoreAudio
import AudioToolbox

struct AudioDeviceInfo: Identifiable, Hashable {
    let id: AudioDeviceID
    let name: String
    let hasInput: Bool
    let hasOutput: Bool

    static func allDevices() -> [AudioDeviceInfo] {
        var address = AudioObjectPropertyAddress(mSelector:kAudioHardwarePropertyDevices,
                                                 mScope:kAudioObjectPropertyScopeGlobal,
                                                 mElement:kAudioObjectPropertyElementMain)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size) == noErr else { return [] }
        let count = Int(size) / MemoryLayout<AudioDeviceID>.size
        var ids = [AudioDeviceID](repeating:0, count:count)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &ids) == noErr else { return [] }
        return ids.compactMap { id in
            let name = deviceName(id)
            return AudioDeviceInfo(id:id, name:name, hasInput:streamCount(id, scope:kAudioDevicePropertyScopeInput) > 0,
                                   hasOutput:streamCount(id, scope:kAudioDevicePropertyScopeOutput) > 0)
        }
    }

    static func defaultOutputID() -> AudioDeviceID? {
        defaultDevice(kAudioHardwarePropertyDefaultOutputDevice)
    }
    static func defaultInputID() -> AudioDeviceID? {
        defaultDevice(kAudioHardwarePropertyDefaultInputDevice)
    }
    private static func defaultDevice(_ selector: AudioObjectPropertySelector) -> AudioDeviceID? {
        var address = AudioObjectPropertyAddress(mSelector:selector, mScope:kAudioObjectPropertyScopeGlobal, mElement:kAudioObjectPropertyElementMain)
        var id = AudioDeviceID(0); var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        let result = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &id)
        return result == noErr ? id : nil
    }
    private static func deviceName(_ id: AudioDeviceID) -> String {
        var address = AudioObjectPropertyAddress(mSelector:kAudioObjectPropertyName, mScope:kAudioObjectPropertyScopeGlobal, mElement:kAudioObjectPropertyElementMain)
        var value: CFString = "" as CFString; var size = UInt32(MemoryLayout<CFString>.size)
        let result = withUnsafeMutablePointer(to:&value) {
            AudioObjectGetPropertyData(id, &address, 0, nil, &size, $0)
        }
        return result == noErr ? value as String : "Audio Device \(id)"
    }
    private static func streamCount(_ id: AudioDeviceID, scope: AudioObjectPropertyScope) -> Int {
        var address = AudioObjectPropertyAddress(mSelector:kAudioDevicePropertyStreams, mScope:scope, mElement:kAudioObjectPropertyElementMain)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(id, &address, 0, nil, &size) == noErr else { return 0 }
        return Int(size) / MemoryLayout<AudioStreamID>.size
    }
}
