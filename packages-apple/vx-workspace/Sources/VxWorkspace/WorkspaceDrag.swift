import Foundation

public enum WorkspaceDrag {
    public static func verticalSpeed(at location: CGPoint, in list: CGRect) -> CGFloat {
        guard list.height > 0, list.minX - 20 ... list.maxX + 20 ~= location.x else { return 0 }
        let band: CGFloat = 36
        if location.y > list.minY, location.y < list.minY + band { return -8 * (1 - (location.y - list.minY) / band) - 1 }
        if location.y < list.maxY, location.y > list.maxY - band { return 8 * (1 - (list.maxY - location.y) / band) + 1 }
        return 0
    }

    public static func nextOffset(x: CGFloat, viewport: CGRect, first: CGRect, last: CGRect) -> CGFloat? {
        let speed = max(0, x - viewport.maxX + 24) - max(0, viewport.minX + 24 - x)
        guard speed != 0 else { return nil }
        let current = viewport.minX - first.minX
        let limit = max(0, last.maxX - first.minX - viewport.width)
        let next = min(max(current + speed * 0.5, 0), limit)
        guard abs(next - current) >= 0.5 else { return nil }
        return next
    }

    public static func fractions(_ values: [Double], count: Int) -> [Double] {
        guard count > 0 else { return [] }
        let total = values.reduce(0, +)
        guard values.count == count, values.allSatisfy({ $0.isFinite && $0 > 0 }), total.isFinite else {
            return Array(repeating: 1 / Double(count), count: count)
        }
        return values.map { $0 / total }
    }
}
