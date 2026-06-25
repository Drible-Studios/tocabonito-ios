// TocaBonitoTests/Data/Downloads/CircuitBreakerTests.swift
import Testing
import Foundation
@testable import TocaBonito

@Suite("CircuitBreaker")
struct CircuitBreakerTests {

    @Test func startsClosedAndAllowsRequests() {
        var cb = CircuitBreaker(threshold: 3, cooldown: 60)
        #expect(cb.shouldAllow(now: Date()) == true)
    }

    @Test func opensAfterThresholdFailures() {
        var cb = CircuitBreaker(threshold: 3, cooldown: 60)
        let now = Date()
        cb.recordFailure(at: now)
        cb.recordFailure(at: now.addingTimeInterval(1))
        cb.recordFailure(at: now.addingTimeInterval(2))
        #expect(cb.shouldAllow(now: now.addingTimeInterval(3)) == false)
    }

    @Test func doesNotOpenIfFailuresSpreadBeyondWindow() {
        var cb = CircuitBreaker(threshold: 3, cooldown: 60)
        let now = Date()
        cb.recordFailure(at: now)
        cb.recordFailure(at: now.addingTimeInterval(31))
        cb.recordFailure(at: now.addingTimeInterval(62))
        #expect(cb.shouldAllow(now: now.addingTimeInterval(63)) == true)
    }

    @Test func closesAfterCooldown() {
        var cb = CircuitBreaker(threshold: 3, cooldown: 60)
        let now = Date()
        cb.recordFailure(at: now)
        cb.recordFailure(at: now)
        cb.recordFailure(at: now)
        #expect(cb.shouldAllow(now: now.addingTimeInterval(61)) == true)
    }

    @Test func successResets() {
        var cb = CircuitBreaker(threshold: 3, cooldown: 60)
        let now = Date()
        cb.recordFailure(at: now)
        cb.recordFailure(at: now)
        cb.recordSuccess()
        cb.recordFailure(at: now)
        #expect(cb.shouldAllow(now: now.addingTimeInterval(1)) == true)
    }
}
