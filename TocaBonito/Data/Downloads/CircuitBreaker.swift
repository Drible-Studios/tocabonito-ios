// TocaBonito/Data/Downloads/CircuitBreaker.swift
import Foundation

struct CircuitBreaker: Sendable {
    private let threshold: Int
    private let cooldown: TimeInterval
    private var failures: [Date] = []
    private var lastOpened: Date?

    init(threshold: Int = 3, cooldown: TimeInterval = 60) {
        self.threshold = threshold
        self.cooldown = cooldown
    }

    mutating func recordFailure(at date: Date = Date()) {
        failures.append(date)
        failures = failures.filter { date.timeIntervalSince($0) < cooldown }
        if failures.count >= threshold {
            lastOpened = date
        }
    }

    mutating func recordSuccess() {
        failures.removeAll()
        lastOpened = nil
    }

    func shouldAllow(now: Date = Date()) -> Bool {
        guard let opened = lastOpened else { return true }
        return now.timeIntervalSince(opened) >= cooldown
    }
}
