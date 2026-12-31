struct GetBrightness: Sendable {
    private let brightness: any BrightnessController

    init(brightness: any BrightnessController) {
        self.brightness = brightness
    }

    func execute() throws -> BrightnessState {
        try brightness.currentState()
    }
}

struct SetBrightness: Sendable {
    private let brightness: any BrightnessController

    init(brightness: any BrightnessController) {
        self.brightness = brightness
    }

    func execute(_ value: Float) throws {
        let state = try brightness.currentState()
        guard state.isAvailable else { throw ActionError.brightnessUnavailable }
        try brightness.setBrightness(min(1, max(0, value)))
    }
}
