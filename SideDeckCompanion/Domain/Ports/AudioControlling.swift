/// Port for Mac volume and mute. Data implements this with Core Audio.
protocol AudioControlling: Sendable {
    func currentState() throws -> AudioState
    func setVolume(_ volume: Float) throws
    func setMuted(_ isMuted: Bool) throws
    func observeState() -> AsyncStream<AudioState>
}
