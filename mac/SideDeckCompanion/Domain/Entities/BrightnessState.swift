/// Current display brightness. Values are clamped to 0...1.
struct BrightnessState: Equatable, Sendable {
    var value: Float
    var isAvailable: Bool
}
