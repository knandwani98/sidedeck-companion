import Foundation
import Testing
@testable import SideDeckCompanion

struct ActionUseCaseTests {
    @Test func setVolumeClampsToUnitRange() throws {
        let audio = FakeAudioController(state: AudioState(volume: 0.5, isMuted: false, canControlVolume: true))
        let setVolume = SetVolume(audio: audio)

        try setVolume.execute(1.8)
        #expect(audio.state.volume == 1)

        try setVolume.execute(-0.2)
        #expect(audio.state.volume == 0)
    }

    @Test func setVolumeFailsWhenOutputHasNoControl() {
        let audio = FakeAudioController(state: AudioState(volume: 0, isMuted: false, canControlVolume: false))
        let setVolume = SetVolume(audio: audio)

        #expect(throws: ActionError.volumeUnavailable) {
            try setVolume.execute(0.4)
        }
    }

    @Test func setBrightnessClampsAndFailsWhenUnavailable() throws {
        let available = FakeBrightnessController(state: BrightnessState(value: 0.5, isAvailable: true))
        try SetBrightness(brightness: available).execute(2)
        #expect(available.state.value == 1)

        let unavailable = FakeBrightnessController(state: BrightnessState(value: 0, isAvailable: false))
        #expect(throws: ActionError.brightnessUnavailable) {
            try SetBrightness(brightness: unavailable).execute(0.3)
        }
    }

    @Test func shortcutRequiresAccessibility() {
        let keyboard = FakeKeyboardPoster(trusted: false)
        let post = PostKeyboardShortcut(keyboard: keyboard)

        #expect(throws: ActionError.accessibilityRequired) {
            try post.execute(.phase1Test)
        }
        #expect(keyboard.posted.isEmpty)
    }
}

private final class FakeAudioController: AudioControlling, @unchecked Sendable {
    var state: AudioState

    init(state: AudioState) {
        self.state = state
    }

    func currentState() throws -> AudioState { state }

    func setVolume(_ volume: Float) throws {
        state.volume = volume
    }

    func setMuted(_ isMuted: Bool) throws {
        state.isMuted = isMuted
    }

    func observeState() -> AsyncStream<AudioState> {
        AsyncStream { continuation in
            continuation.yield(state)
            continuation.finish()
        }
    }
}

private final class FakeBrightnessController: BrightnessController, @unchecked Sendable {
    var state: BrightnessState

    init(state: BrightnessState) {
        self.state = state
    }

    func currentState() throws -> BrightnessState { state }

    func setBrightness(_ value: Float) throws {
        state.value = value
    }
}

private final class FakeKeyboardPoster: KeyboardShortcutPosting, @unchecked Sendable {
    var trusted: Bool
    var posted: [KeyboardShortcut] = []

    init(trusted: Bool) {
        self.trusted = trusted
    }

    func isAccessibilityTrusted() -> Bool { trusted }
    func promptForAccessibilityTrust() {}
    func openAccessibilitySettings() {}

    func post(_ shortcut: KeyboardShortcut) throws {
        posted.append(shortcut)
    }
}
