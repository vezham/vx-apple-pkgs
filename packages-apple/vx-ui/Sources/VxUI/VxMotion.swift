import SwiftUI
#if os(macOS)
import AppKit
#elseif os(iOS)
import UIKit
#endif

/// Resolve at the point of use so changes to accessibility and power settings take effect immediately.
public struct VxMotion: Sendable {
    public let instant: Bool
    public let reduced: Bool

    public init(reduceMotion: Bool, instant: Bool = false) {
        self.instant = instant
        reduced = instant || reduceMotion
    }

    @MainActor public static func system(instant: Bool = false, conserve: Bool = false) -> Self {
        #if os(macOS)
        let accessibility = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        #else
        let accessibility = UIAccessibility.isReduceMotionEnabled
        #endif
        let info = ProcessInfo.processInfo
        let saving = conserve && (info.isLowPowerModeEnabled || info.thermalState.rawValue >= ProcessInfo.ThermalState.serious.rawValue)
        return Self(reduceMotion: accessibility || saving, instant: instant)
    }

    #if os(macOS)
    private let easeDuration = 0.18
    private let snappyDuration = 0.26
    #else
    private let easeDuration = 0.2
    private let snappyDuration = 0.28
    #endif

    private var calm: Animation { .easeInOut(duration: instant ? 0 : easeDuration) }
    public var spring: Animation { spring(initialVelocity: 0) }
    public func spring(initialVelocity: Double) -> Animation {
        reduced ? calm : .interpolatingSpring(mass: 1, stiffness: 320, damping: 30, initialVelocity: initialVelocity)
    }
    public var snappy: Animation { reduced ? calm : .snappy(duration: snappyDuration) }
    public var bouncy: Animation { reduced ? calm : .bouncy(duration: 0.35, extraBounce: 0.08) }
    public var collapse: Animation { reduced ? calm : .interpolatingSpring(mass: 1, stiffness: 300, damping: 26) }
    public var dockDuration: Double { instant ? 0 : reduced ? easeDuration : 0.3 }
    public var dock: Animation { reduced ? calm : .smooth(duration: dockDuration) }
    public var peek: Animation { reduced ? calm : .interpolatingSpring(mass: 1, stiffness: 380, damping: 34) }

    public func push(forward: Bool?) -> AnyTransition {
        guard let forward, !reduced else { return .opacity }
        return .push(from: forward ? .trailing : .leading)
    }
}
