struct ToggleMute: Sendable {
    private let audio: any AudioControlling

    init(audio: any AudioControlling) {
        self.audio = audio
    }

    func execute() throws -> AudioState {
        let state = try audio.currentState()
        guard state.canControlVolume else { throw ActionError.volumeUnavailable }
        try audio.setMuted(!state.isMuted)
        return try audio.currentState()
    }
}
