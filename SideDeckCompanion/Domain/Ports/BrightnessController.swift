/// Port for display brightness. Data implements this behind DisplayServices.
protocol BrightnessController: Sendable {
    func currentState() throws -> BrightnessState
    func setBrightness(_ value: Float) throws
}
