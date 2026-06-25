// TocaBonitoTests/Data/Downloads/NetworkObserverTests.swift
import Testing
import Foundation
@testable import TocaBonito

@Suite("NetworkObserver")
struct NetworkObserverTests {

    @Test func initialTypeIsResolved() async {
        let observer = NetworkObserver()
        await observer.start()
        let type = await observer.currentType
        // On simulator, should be wifi or none (not cellular)
        #expect(type == .wifi || type == .none)
        await observer.stop()
    }

    @Test func changesStreamEmitsValues() async {
        let observer = NetworkObserver()
        await observer.start()
        let stream = await observer.changes()
        var receivedType: NetworkType?
        for await type in stream {
            receivedType = type
            break // take first emission
        }
        #expect(receivedType != nil)
        await observer.stop()
    }
}
