import Foundation

/// Implements the published FSRS-6 model with deterministic learning steps.
public struct FSRSScheduler: Sendable {
    public let parameters: FSRSParameters

    private static let secondsPerDay: TimeInterval = 86_400
    private static let stabilityLimits = 0.001...36_500.0
    private static let difficultyLimits = 1.0...10.0
    private var weights: [Double] { parameters.weights }
    private var decay: Double { -weights[20] }
    private var factor: Double { expm1(log(0.9) / decay) }

    public init(parameters: FSRSParameters = .defaultFSRS6) {
        self.parameters = parameters
    }

    public func preview(card: FSRSCard, now: Date) -> [FSRSRating: (card: FSRSCard, log: FSRSReviewLog)] {
        Dictionary(uniqueKeysWithValues: FSRSRating.allCases.map { rating in
            (rating, review(card: card, rating: rating, now: now))
        })
    }

    public func review(
        card: FSRSCard, rating: FSRSRating, now: Date
    ) -> (card: FSRSCard, log: FSRSReviewLog) {
        let elapsed = elapsedDays(card, now: now)
        let reviewDate = max(now, card.lastReview ?? now)
        var next = card
        next.elapsedDays = elapsed
        next.lastReview = reviewDate
        next.reps = increment(card.reps)
        if card.state == .review && rating == .again { next.lapses = increment(card.lapses) }
        (next.stability, next.difficulty) = memoryAfterReview(card, rating: rating, elapsed: elapsed)

        let step = learningDelay(card, rating: rating)
        if let step, step.duration < Self.secondsPerDay {
            next.state = step.state
            next.learningStep = step.index
            next.scheduledDays = 0
            next.due = reviewDate.addingTimeInterval(step.duration)
        } else {
            next.state = .review
            next.learningStep = 0
            let interval = intervalDays(
                card: card, rating: rating, stability: next.stability, elapsed: elapsed
            )
            if let step {
                next.scheduledDays = min(parameters.maximumInterval, Int(step.duration / Self.secondsPerDay))
                let duration = min(step.duration, Double(parameters.maximumInterval) * Self.secondsPerDay)
                next.due = reviewDate.addingTimeInterval(duration)
            } else {
                next.scheduledDays = interval
                next.due = reviewDate.addingTimeInterval(Double(interval) * Self.secondsPerDay)
            }
        }

        return (next, FSRSReviewLog(
            cardID: card.id, reviewedAt: reviewDate, rating: rating, previousState: card.state,
            elapsedDays: elapsed, scheduledDays: next.scheduledDays, nextDue: next.due
        ))
    }

    public func retrievability(card: FSRSCard, now: Date) -> Double {
        guard card.state != .new, card.lastReview != nil, card.stability > 0 else { return 0 }
        return recallProbability(elapsedDays(card, now: now), stability: card.stability)
    }

    private func elapsedDays(_ card: FSRSCard, now: Date) -> Int {
        guard let previous = card.lastReview else { return 0 }
        let currentDay = floor(now.timeIntervalSince1970 / Self.secondsPerDay)
        let previousDay = floor(previous.timeIntervalSince1970 / Self.secondsPerDay)
        let days = currentDay - previousDay
        guard days.isFinite, days > 0 else { return 0 }
        return Int(min(days, Double(Int32.max)))
    }

    private func recallProbability(_ days: Int, stability: Double) -> Double {
        let boundedStability = bounded(stability, to: Self.stabilityLimits)
        return pow(1 + factor * Double(days) / boundedStability, decay)
    }

    private func initialDifficulty(_ rating: FSRSRating) -> Double {
        weights[4] - expm1(weights[5] * Double(rating.rawValue - 1))
    }

    private func memoryAfterReview(
        _ card: FSRSCard, rating: FSRSRating, elapsed: Int
    ) -> (stability: Double, difficulty: Double) {
        if card.state == .new || card.stability <= 0 {
            return (
                weights[rating.rawValue - 1],
                bounded(initialDifficulty(rating), to: Self.difficultyLimits)
            )
        }

        let oldDifficulty = bounded(card.difficulty, to: Self.difficultyLimits)
        let oldStability = bounded(card.stability, to: Self.stabilityLimits)
        let adjustment = weights[6] * Double(3 - rating.rawValue) * (10 - oldDifficulty) / 9
        let difficulty = weights[7] * initialDifficulty(.easy) + (1 - weights[7]) * (oldDifficulty + adjustment)
        let stability: Double
        if elapsed == 0 {
            let exponent = weights[17] * (Double(rating.rawValue - 3) + weights[18])
            let growth = exp(exponent) * pow(oldStability, -weights[19])
            stability = oldStability * (rating == .again ? growth : max(1, growth))
        } else {
            let recall = recallProbability(elapsed, stability: oldStability)
            if rating == .again {
                let afterLapse = weights[11] * pow(oldDifficulty, -weights[12])
                    * expm1(weights[13] * log1p(oldStability)) * exp(weights[14] * (1 - recall))
                stability = min(afterLapse, oldStability * exp(-weights[17] * weights[18]))
            } else {
                let ratingFactor = rating == .hard ? weights[15] : rating == .easy ? weights[16] : 1
                let growth = exp(weights[8]) * (11 - oldDifficulty) * pow(oldStability, -weights[9])
                    * expm1(weights[10] * (1 - recall)) * ratingFactor
                stability = oldStability * (1 + growth)
            }
        }
        return (bounded(stability, to: Self.stabilityLimits), bounded(difficulty, to: Self.difficultyLimits))
    }

    private func rawInterval(_ stability: Double) -> Int {
        let ideal = stability * expm1(log(parameters.requestRetention) / decay) / factor
        let clamped = min(Double(parameters.maximumInterval), max(1, ideal.rounded()))
        return Int(clamped)
    }

    private func intervalDays(
        card: FSRSCard, rating: FSRSRating, stability: Double, elapsed: Int
    ) -> Int {
        guard card.state == .review, rating != .again else { return rawInterval(stability) }
        let candidates = [FSRSRating.hard, .good, .easy].map { grade in
            rawInterval(grade == rating ? stability : memoryAfterReview(card, rating: grade, elapsed: elapsed).stability)
        }
        let hard = min(candidates[0], candidates[1])
        let good = min(parameters.maximumInterval, max(candidates[1], hard + 1))
        let easy = min(parameters.maximumInterval, max(candidates[2], good + 1))
        return [hard, good, easy][rating.rawValue - 2]
    }

    private struct LearningDelay {
        let state: FSRSState
        let index: Int
        let duration: TimeInterval
    }

    private func learningDelay(_ card: FSRSCard, rating: FSRSRating) -> LearningDelay? {
        guard rating != .easy else { return nil }
        let steps: [TimeInterval]
        let state: FSRSState
        switch card.state {
        case .new, .learning:
            steps = parameters.learningSteps
            state = .learning
        case .review:
            guard rating == .again else { return nil }
            steps = parameters.relearningSteps
            state = .relearning
        case .relearning:
            steps = parameters.relearningSteps
            state = .relearning
        }
        guard let first = steps.first else { return nil }
        let current = card.state == .new || card.state == .review
            ? 0 : min(max(0, card.learningStep), steps.count - 1)
        switch rating {
        case .again:
            return LearningDelay(state: state, index: 0, duration: first)
        case .hard:
            let duration = steps.count > 1 ? (first + steps[1]) / 2 : first * 1.5
            return LearningDelay(state: state, index: current, duration: (duration / 60).rounded() * 60)
        case .good:
            guard steps.indices.contains(current + 1) else { return nil }
            return LearningDelay(state: state, index: current + 1, duration: steps[current + 1])
        case .easy:
            return nil
        }
    }

    private func bounded(_ value: Double, to range: ClosedRange<Double>) -> Double {
        value.isNaN ? range.lowerBound : min(range.upperBound, max(range.lowerBound, value))
    }

    private func increment(_ value: Int) -> Int {
        min(max(0, value), Int.max - 1) + 1
    }
}
