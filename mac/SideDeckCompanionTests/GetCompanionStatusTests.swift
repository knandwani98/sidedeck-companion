import Testing
@testable import SideDeckCompanion

struct GetCompanionStatusTests {
    @Test func returnsStatusFromProvider() {
        let provider = FakeCompanionStatusProvider(
            status: CompanionStatus(summary: "Ready")
        )
        let useCase = GetCompanionStatus(statusProvider: provider)

        #expect(useCase.execute() == CompanionStatus(summary: "Ready"))
    }
}

private struct FakeCompanionStatusProvider: CompanionStatusProviding {
    let status: CompanionStatus

    func currentStatus() -> CompanionStatus {
        status
    }
}
