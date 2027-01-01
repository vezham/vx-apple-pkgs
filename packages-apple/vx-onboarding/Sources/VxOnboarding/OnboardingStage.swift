import Foundation

public enum OnboardingStage<Step: Hashable>: Hashable {
    case launch, home, overview
    case step(Step)
    public var stop: Step? {
        if case .step(let s) = self { return s }
        return nil
    }
}

/// A stable step identifier can be saved by the host without storing import data.
public struct SetupProgress<Step: Hashable> {
    public let steps: [Step]
    public let selected: Step?
    public init(steps: [Step], resume: Step?) {
        self.steps = steps
        selected = resume.flatMap { steps.contains($0) ? $0 : nil } ?? steps.first
    }
    public var index: Int? { selected.flatMap { steps.firstIndex(of: $0) } }
    public var fraction: Double { index.map { Double($0 + 1) / Double(steps.count) } ?? 0 }
    public func step(offset: Int) -> Step? {
        guard let index, steps.indices.contains(index + offset) else { return nil }
        return steps[index + offset]
    }
}

public enum ImportSelectionMode: Sendable { case all, custom }
