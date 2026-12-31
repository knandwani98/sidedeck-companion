/// Current Mac output volume. Values are clamped to 0...1.
struct AudioState: Equatable, Sendable {
    var volume: Float
    var isMuted: Bool
    var canControlVolume: Bool
}
