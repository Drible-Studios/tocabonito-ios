import Testing
@testable import TocaBonito

@Suite("DownloadStateMachine")
struct DownloadStateMachineTests {

    // MARK: - Valid transitions

    @Test(arguments: [
        (DownloadState.queued, DownloadState.resolving),
        (.queued, .cancelled),
        (.resolving, .downloading),
        (.resolving, .failed),
        (.downloading, .paused),
        (.downloading, .verifying),
        (.downloading, .failed),
        (.downloading, .cancelled),
        (.paused, .queued),
        (.paused, .resolving),
        (.paused, .cancelled),
        (.verifying, .completed),
        (.verifying, .failed),
        (.failed, .queued),
        (.failed, .cancelled),
    ])
    func validTransitions(from: DownloadState, to: DownloadState) throws {
        let result = try DownloadStateMachine.transition(from: from, to: to)
        #expect(result == to)
    }

    // MARK: - Invalid transitions

    @Test(arguments: [
        (DownloadState.queued, DownloadState.downloading),
        (.queued, .completed),
        (.queued, .paused),
        (.resolving, .paused),
        (.resolving, .completed),
        (.downloading, .queued),
        (.downloading, .resolving),
        (.paused, .downloading),
        (.paused, .completed),
        (.completed, .queued),
        (.completed, .downloading),
        (.cancelled, .queued),
        (.cancelled, .downloading),
    ])
    func invalidTransitions(from: DownloadState, to: DownloadState) {
        #expect(throws: DownloadError.self) {
            try DownloadStateMachine.transition(from: from, to: to)
        }
    }

    @Test func canTransitionReturnsCorrectBool() {
        #expect(DownloadStateMachine.canTransition(from: .queued, to: .resolving) == true)
        #expect(DownloadStateMachine.canTransition(from: .queued, to: .completed) == false)
    }

    @Test func allStatesHaveAtLeastOneValidTransition() {
        let nonTerminal: [DownloadState] = [.queued, .resolving, .downloading, .paused, .verifying, .failed]
        let allStates = DownloadState.allCases
        for state in nonTerminal {
            let hasTransition = allStates.contains { DownloadStateMachine.canTransition(from: state, to: $0) }
            #expect(hasTransition, "State \(state) has no valid transitions")
        }
    }

    @Test func terminalStatesHaveNoTransitions() {
        let terminal: [DownloadState] = [.completed, .cancelled]
        let allStates = DownloadState.allCases
        for state in terminal {
            for target in allStates {
                #expect(DownloadStateMachine.canTransition(from: state, to: target) == false,
                        "\(state) should not transition to \(target)")
            }
        }
    }
}
