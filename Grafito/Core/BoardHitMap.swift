import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

// Row margins and rounding gaps belong to the nearest visible key in that row.
struct BoardHitMap {
    let bounds: CGRect
    let rows: [[(index: Int, frame: CGRect)]]

    func key(at point: CGPoint) -> Int? {
        guard bounds.width > 0, bounds.height > 0, !rows.isEmpty, bounds.contains(point) else { return nil }
        let row = min(rows.count - 1, Int((point.y - bounds.minY) * CGFloat(rows.count) / bounds.height))
        let keys = rows[row]
        for (left, right) in zip(keys, keys.dropFirst()) {
            if point.x < (left.frame.maxX + right.frame.minX) / 2 { return left.index }
        }
        return keys.last?.index
    }
}
