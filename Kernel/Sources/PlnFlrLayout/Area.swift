public enum FootprintDecision: Equatable, Sendable {
    case separated
    case overlaps(areaMm2: Int)
    case unmeasured
}

/// Shoelace area in mm². Matches pyclipper.Area for simple polygons.
public func areaMm2(_ vertices: [Vertex]) -> Int {
    guard vertices.count >= 3 else { return 0 }
    var sum = 0
    for i in vertices.indices {
        let j = (i + 1) % vertices.count
        sum += vertices[i].xMm * vertices[j].yMm
        sum -= vertices[j].xMm * vertices[i].yMm
    }
    return abs(sum) / 2
}

private func footprintCells(_ room: Room) -> ([AABB], [[AABB]])? {
    guard isOrthogonal(room.outer.vertices) else { return nil }
    let outer = orthogonalRects(room.outer.vertices)
    guard !outer.isEmpty else { return nil }
    var holes: [[AABB]] = []
    for hole in room.holes {
        guard isOrthogonal(hole.vertices) else { return nil }
        let rects = orthogonalRects(hole.vertices)
        guard !rects.isEmpty else { return nil }
        holes.append(rects)
    }
    return (outer, holes)
}

private func isConvexRing(_ vertices: [Vertex]) -> Bool {
    let points = normalizeRing(vertices)
    guard points.count >= 3 else { return false }
    var turn = 0
    for i in points.indices {
        let a = points[i]
        let b = points[(i + 1) % points.count]
        let c = points[(i + 2) % points.count]
        let cross = (b.xMm - a.xMm) * (c.yMm - a.yMm) - (b.yMm - a.yMm) * (c.xMm - a.xMm)
        guard cross != 0 else { continue }
        let direction = cross > 0 ? 1 : -1
        if turn == 0 { turn = direction } else if turn != direction { return false }
    }
    return true
}

public func footprintOverlap(_ a: Room, _ b: Room) -> FootprintDecision {
    if let (cellsA, holesA) = footprintCells(a), let (cellsB, holesB) = footprintCells(b) {
        var area = 0
        for cell in cellsA {
            for other in cellsB {
                guard let hit = cell.intersection(other) else { continue }
                var parts = [hit]
                for cut in (holesA + holesB).flatMap({ $0 }) {
                    parts = parts.flatMap { $0.subtracting(cut) }
                }
                area += parts.reduce(0) { $0 + $1.width * $1.height }
            }
        }
        return area > 0 ? .overlaps(areaMm2: area) : .separated
    }
    guard a.holes.isEmpty, b.holes.isEmpty,
          isConvexRing(a.outer.vertices), isConvexRing(b.outer.vertices) else { return .unmeasured }
    let clipped = intersectConvex(a.outer.vertices, b.outer.vertices)
    guard clipped.count >= 3 else { return .separated }
    let area = areaMm2(clipped)
    return area > 0 ? .overlaps(areaMm2: area) : .separated
}
