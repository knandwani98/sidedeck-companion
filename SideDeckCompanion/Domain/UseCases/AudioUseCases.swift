struct GetAudioState: Sendable {
    private let audio: any AudioControlling

    init(audio: any AudioControlling) {
        self.audio = audio
    }

    func execute() throws -> AudioState {
        try audio.currentState()
    }
}

struct SetVolume: Sendable {
    private let audio: any AudioControlling

    init(audio: any AudioControlling) {
        self.audio = audio
    }

    func execute(_ volume: Float) throws {
        let state = try audio.currentState()
        guard state.canControlVolume else { throw ActionError.volumeUnavailable }
        try audio.setVolume(min(1, max(0, volume)))
    }
}

struct SetMuted: Sendable {
    private let audio: any AudioControlling

    init(audio: any AudioControlling) {
        self.audio = audio
    }

    func execute(_ isMuted: Bool) throws {
        let state = try audio.currentState()
        guard state.canControlVolume else { throw ActionError.volumeUnavailable }
        try audio.setMuted(isMuted)
    }
}

struct ObserveAudioState: Sendable {
    private let audio: any AudioControlling

    init(audio: any AudioControlling) {
        self.audio = audio
    }

    func execute() -> AsyncStream<AudioState> {
        audio.observeState()
    }
}
