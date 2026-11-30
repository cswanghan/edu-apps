import Foundation

public struct FSRSParameters: Sendable, Equatable {
    // FSRS-6 weights from Open Spaced Repetition's published model.
    public static let defaultWeights: [Double] = [
        0.212, 1.2931, 2.3065, 8.2956, 6.4133, 0.8334, 3.0194,
        0.001, 1.8722, 0.1666, 0.796, 1.4835, 0.0614, 0.2629,
        1.6483, 0.6014, 1.8729, 0.5425, 0.0912, 0.0658, 0.1542
    ]

    public static let defaultFSRS6 = FSRSParameters(
        validatedWeights: defaultWeights, requestRetention: 0.9,
        maximumInterval: 36_500, learningSteps: [60, 600], relearningSteps: [600]
    )

    public let weights: [Double]
    public let requestRetention: Double
    public let maximumInterval: Int
    public let learningSteps: [TimeInterval]
    public let relearningSteps: [TimeInterval]

    /// Configured learning and relearning steps are expressed in seconds.
    public init?(
        weights: [Double] = Self.defaultWeights,
        requestRetention: Double = 0.9,
        maximumInterval: Int = 36_500,
        learningSteps: [TimeInterval] = [60, 600],
        relearningSteps: [TimeInterval] = [600]
    ) {
        let bounds: [ClosedRange<Double>] = [
            0.001...100, 0.001...100, 0.001...100, 0.001...100, 1...10, 0.001...4, 0.001...4,
            0.001...0.75, 0...4.5, 0...0.8, 0.001...3.5, 0.001...5, 0.001...0.25,
            0.001...0.9, 0...4, 0...1, 1...6, 0...2, 0...2, 0.01...0.8, 0.1...0.8
        ]
        guard weights.count == bounds.count,
              zip(weights, bounds).allSatisfy({ $1.contains($0) }),
              requestRetention > 0, requestRetention <= 1,
              (1...36_500).contains(maximumInterval),
              (learningSteps + relearningSteps).allSatisfy({ (60...86_400).contains($0) })
        else { return nil }

        if relearningSteps.count > 1 {
            let expression = log(weights[11]) + log(expm1(weights[13] * log(2))) + weights[14] * 0.3
            let ceiling = min(2, max(0.01, sqrt(max(0, -expression / Double(relearningSteps.count)))))
            guard weights[17] <= ceiling, weights[18] <= ceiling else { return nil }
        }

        self.init(
            validatedWeights: weights, requestRetention: requestRetention,
            maximumInterval: maximumInterval, learningSteps: learningSteps, relearningSteps: relearningSteps
        )
    }

    private init(
        validatedWeights: [Double], requestRetention: Double,
        maximumInterval: Int, learningSteps: [TimeInterval], relearningSteps: [TimeInterval]
    ) {
        weights = validatedWeights
        self.requestRetention = requestRetention
        self.maximumInterval = maximumInterval
        self.learningSteps = learningSteps
        self.relearningSteps = relearningSteps
    }
}
