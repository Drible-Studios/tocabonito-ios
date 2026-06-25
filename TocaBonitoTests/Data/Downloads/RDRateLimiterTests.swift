// TocaBonitoTests/Data/Downloads/RDRateLimiterTests.swift
import Testing
import Foundation
@testable import TocaBonito

@Suite("RDRateLimiter")
struct RDRateLimiterTests {

    @Test func allowsRequestsUpToLimit() async {
        let limiter = RDRateLimiter(maxTokens: 3, refillInterval: 60)
        for _ in 0..<3 {
            let acquired = await limiter.tryAcquire()
            #expect(acquired == true)
        }
    }

    @Test func blocksAfterLimit() async {
        let limiter = RDRateLimiter(maxTokens: 2, refillInterval: 60)
        _ = await limiter.tryAcquire()
        _ = await limiter.tryAcquire()
        let third = await limiter.tryAcquire()
        #expect(third == false)
    }

    @Test func refillsAfterInterval() async {
        let limiter = RDRateLimiter(maxTokens: 1, refillInterval: 0.1)
        _ = await limiter.tryAcquire()
        let blocked = await limiter.tryAcquire()
        #expect(blocked == false)

        try? await Task.sleep(for: .milliseconds(150))
        let afterRefill = await limiter.tryAcquire()
        #expect(afterRefill == true)
    }
}
