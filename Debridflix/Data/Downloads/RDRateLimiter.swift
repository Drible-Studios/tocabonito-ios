// Debridflix/Data/Downloads/RDRateLimiter.swift
import Foundation

actor RDRateLimiter {
    private let maxTokens: Int
    private let refillInterval: TimeInterval
    private var tokens: Int
    private var lastRefill: Date

    init(maxTokens: Int = 10, refillInterval: TimeInterval = 60) {
        self.maxTokens = maxTokens
        self.refillInterval = refillInterval
        self.tokens = maxTokens
        self.lastRefill = Date()
    }

    func tryAcquire() -> Bool {
        refill()
        guard tokens > 0 else { return false }
        tokens -= 1
        return true
    }

    func acquire() async {
        while !tryAcquire() {
            try? await Task.sleep(for: .milliseconds(500))
        }
    }

    private func refill() {
        let now = Date()
        let elapsed = now.timeIntervalSince(lastRefill)
        if elapsed >= refillInterval {
            tokens = maxTokens
            lastRefill = now
        }
    }
}
