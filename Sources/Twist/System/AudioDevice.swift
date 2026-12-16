import AudioToolbox
import CoreAudio

/// Гучність і mute пристрою за замовчуванням (вихід або вхід) через CoreAudio.
enum AudioDevice {
    static func volume(input: Bool) -> Double? {
        read(kAudioHardwareServiceDeviceProperty_VirtualMainVolume, input: input, Float32(0)).map(Double.init)
    }

    @discardableResult
    static func setVolume(_ value: Double, input: Bool) -> Bool {
        write(kAudioHardwareServiceDeviceProperty_VirtualMainVolume, input: input, Float32(min(max(value, 0), 1)))
    }

    static func isMuted(input: Bool) -> Bool? {
        read(kAudioDevicePropertyMute, input: input, UInt32(0)).map { $0 != 0 }
    }

    @discardableResult
    static func setMuted(_ muted: Bool, input: Bool) -> Bool {
        write(kAudioDevicePropertyMute, input: input, UInt32(muted ? 1 : 0))
    }

    /// Назва поточного аудіовиходу (напр. «DELL S3225QC»).
    static func outputName() -> String? {
        guard let device = defaultDevice(input: false) else { return nil }
        var address = AudioObjectPropertyAddress(mSelector: kAudioObjectPropertyName,
                                                 mScope: kAudioObjectPropertyScopeGlobal,
                                                 mElement: kAudioObjectPropertyElementMain)
        var name: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(device, &address, 0, nil, &size, &name) == noErr else { return nil }
        return name?.takeRetainedValue() as String?
    }

    private static func defaultDevice(input: Bool) -> AudioDeviceID? {
        var id = AudioDeviceID(0)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: input ? kAudioHardwarePropertyDefaultInputDevice : kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        let status = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &id)
        return status == noErr && id != 0 ? id : nil
    }

    private static func address(_ selector: AudioObjectPropertySelector, input: Bool) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: input ? kAudioDevicePropertyScopeInput : kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain)
    }

    private static func read<T: BitwiseCopyable>(_ selector: AudioObjectPropertySelector, input: Bool, _ initial: T) -> T? {
        guard let device = defaultDevice(input: input) else { return nil }
        var addr = address(selector, input: input)
        guard AudioObjectHasProperty(device, &addr) else { return nil }
        var value = initial
        var size = UInt32(MemoryLayout<T>.size)
        return AudioObjectGetPropertyData(device, &addr, 0, nil, &size, &value) == noErr ? value : nil
    }

    private static func write<T: BitwiseCopyable>(_ selector: AudioObjectPropertySelector, input: Bool, _ value: T) -> Bool {
        guard let device = defaultDevice(input: input) else { return false }
        var addr = address(selector, input: input)
        var settable: DarwinBoolean = false
        guard AudioObjectHasProperty(device, &addr),
              AudioObjectIsPropertySettable(device, &addr, &settable) == noErr, settable.boolValue else { return false }
        var v = value
        return AudioObjectSetPropertyData(device, &addr, 0, nil, UInt32(MemoryLayout<T>.size), &v) == noErr
    }
}
