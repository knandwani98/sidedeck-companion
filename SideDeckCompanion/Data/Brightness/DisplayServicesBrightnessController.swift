import CoreGraphics
import Foundation

/// Built-in display brightness through DisplayServices, loaded at runtime.
final class DisplayServicesBrightnessController: BrightnessController, @unchecked Sendable {
    private typealias GetBrightness = @convention(c) (CGDirectDisplayID, UnsafeMutablePointer<Float>) -> Int32
    private typealias SetBrightness = @convention(c) (CGDirectDisplayID, Float) -> Int32

    private let getBrightness: GetBrightness?
    private let setBrightnessFn: SetBrightness?

    init() {
        let handle = dlopen(
            "/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices",
            RTLD_LAZY
        )
        if let handle, let getSymbol = dlsym(handle, "DisplayServicesGetBrightness") {
            getBrightness = unsafeBitCast(getSymbol, to: GetBrightness.self)
        } else {
            getBrightness = nil
        }
        if let handle, let setSymbol = dlsym(handle, "DisplayServicesSetBrightness") {
            setBrightnessFn = unsafeBitCast(setSymbol, to: SetBrightness.self)
        } else {
            setBrightnessFn = nil
        }
    }

    func currentState() throws -> BrightnessState {
        guard let displayID = controllableDisplayID(), let getBrightness else {
            return BrightnessState(value: 0, isAvailable: false)
        }
        var value: Float = 0
        let result = getBrightness(displayID, &value)
        guard result == 0 else {
            return BrightnessState(value: 0, isAvailable: false)
        }
        return BrightnessState(value: value, isAvailable: true)
    }

    func setBrightness(_ value: Float) throws {
        guard let displayID = controllableDisplayID(), let setBrightnessFn else {
            throw ActionError.brightnessUnavailable
        }
        let result = setBrightnessFn(displayID, min(1, max(0, value)))
        guard result == 0 else {
            throw ActionError.underlying("Could not set brightness (\(result)).")
        }
    }

    private func controllableDisplayID() -> CGDirectDisplayID? {
        let main = CGMainDisplayID()
        if CGDisplayIsBuiltin(main) != 0 {
            return main
        }

        var displayCount: UInt32 = 0
        CGGetActiveDisplayList(0, nil, &displayCount)
        var displays = [CGDirectDisplayID](repeating: 0, count: Int(displayCount))
        CGGetActiveDisplayList(displayCount, &displays, &displayCount)
        return displays.first { CGDisplayIsBuiltin($0) != 0 }
    }
}
