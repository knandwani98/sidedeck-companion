import AudioToolbox
import CoreAudio
import Foundation

/// Reads and writes the default output device through Core Audio.
final class CoreAudioController: AudioControlling, @unchecked Sendable {
    private let queue = DispatchQueue(label: "app.sidedeck.companion.audio")
    private let lock = NSLock()
    private var continuations: [UUID: AsyncStream<AudioState>.Continuation] = [:]
    private var observedDeviceID = AudioDeviceID(0)
    private var isObserving = false

    func currentState() throws -> AudioState {
        let deviceID = try defaultOutputDeviceID()
        let canControl = hasVolumeControl(deviceID)
        let volume = canControl ? (try readVolume(deviceID)) : 0
        let muted = (try? readMute(deviceID)) ?? false
        return AudioState(volume: volume, isMuted: muted, canControlVolume: canControl)
    }

    func setVolume(_ volume: Float) throws {
        let deviceID = try defaultOutputDeviceID()
        guard hasVolumeControl(deviceID) else { throw ActionError.volumeUnavailable }
        var value = Float32(min(1, max(0, volume)))
        var address = virtualVolumeAddress()
        let status = AudioObjectSetPropertyData(
            deviceID,
            &address,
            0,
            nil,
            UInt32(MemoryLayout<Float32>.size),
            &value
        )
        guard status == noErr else {
            throw ActionError.underlying("Could not set volume (\(status)).")
        }
        publishCurrentState()
    }

    func setMuted(_ isMuted: Bool) throws {
        let deviceID = try defaultOutputDeviceID()
        var value: UInt32 = isMuted ? 1 : 0
        var address = muteAddress()
        let status = AudioObjectSetPropertyData(
            deviceID,
            &address,
            0,
            nil,
            UInt32(MemoryLayout<UInt32>.size),
            &value
        )
        guard status == noErr else {
            throw ActionError.underlying("Could not set mute (\(status)).")
        }
        publishCurrentState()
    }

    func observeState() -> AsyncStream<AudioState> {
        AsyncStream { continuation in
            let id = UUID()
            self.lock.lock()
            self.continuations[id] = continuation
            self.lock.unlock()
            self.startObservingIfNeeded()
            if let state = try? self.currentState() {
                continuation.yield(state)
            }
            continuation.onTermination = { [weak self] _ in
                self?.removeObserver(id)
            }
        }
    }

    private func startObservingIfNeeded() {
        lock.lock()
        defer { lock.unlock() }
        guard !isObserving else { return }
        isObserving = true

        var defaultDeviceAddress = defaultOutputAddress()
        AudioObjectAddPropertyListenerBlock(
            AudioObjectID(kAudioObjectSystemObject),
            &defaultDeviceAddress,
            queue
        ) { [weak self] _, _ in
            self?.handleDefaultDeviceChanged()
        }

        attachDeviceListenersLocked()
    }

    private func removeObserver(_ id: UUID) {
        lock.lock()
        continuations[id] = nil
        lock.unlock()
    }

    private func handleDefaultDeviceChanged() {
        lock.lock()
        attachDeviceListenersLocked()
        lock.unlock()
        publishCurrentState()
    }

    private func attachDeviceListenersLocked() {
        guard let deviceID = try? defaultOutputDeviceID() else { return }
        observedDeviceID = deviceID

        var volumeAddress = virtualVolumeAddress()
        AudioObjectAddPropertyListenerBlock(deviceID, &volumeAddress, queue) { [weak self] _, _ in
            self?.publishCurrentState()
        }

        var muteAddress = muteAddress()
        AudioObjectAddPropertyListenerBlock(deviceID, &muteAddress, queue) { [weak self] _, _ in
            self?.publishCurrentState()
        }
    }

    private func publishCurrentState() {
        guard let state = try? currentState() else { return }
        lock.lock()
        let observers = Array(continuations.values)
        lock.unlock()
        for continuation in observers {
            continuation.yield(state)
        }
    }

    private func defaultOutputDeviceID() throws -> AudioDeviceID {
        var deviceID = AudioDeviceID(0)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var address = defaultOutputAddress()
        let status = AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &address,
            0,
            nil,
            &size,
            &deviceID
        )
        guard status == noErr, deviceID != 0 else {
            throw ActionError.volumeUnavailable
        }
        return deviceID
    }

    private func hasVolumeControl(_ deviceID: AudioDeviceID) -> Bool {
        var address = virtualVolumeAddress()
        return AudioObjectHasProperty(deviceID, &address)
    }

    private func readVolume(_ deviceID: AudioDeviceID) throws -> Float {
        var volume = Float32(0)
        var size = UInt32(MemoryLayout<Float32>.size)
        var address = virtualVolumeAddress()
        let status = AudioObjectGetPropertyData(deviceID, &address, 0, nil, &size, &volume)
        guard status == noErr else {
            throw ActionError.underlying("Could not read volume (\(status)).")
        }
        return volume
    }

    private func readMute(_ deviceID: AudioDeviceID) throws -> Bool {
        var muted = UInt32(0)
        var size = UInt32(MemoryLayout<UInt32>.size)
        var address = muteAddress()
        let status = AudioObjectGetPropertyData(deviceID, &address, 0, nil, &size, &muted)
        guard status == noErr else {
            throw ActionError.underlying("Could not read mute (\(status)).")
        }
        return muted != 0
    }

    private func defaultOutputAddress() -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
    }

    private func virtualVolumeAddress() -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(
            mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
    }

    private func muteAddress() -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyMute,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
    }
}
