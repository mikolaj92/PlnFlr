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

public enum FootprintDecision: Equatable, Sendable {
    case separated
    case overlaps(areaMm2: Int)
    case undecidable
}

public func footprintOverlap(_ a: Room, _ b: Room) -> FootprintDecision {
    if let area = orthogonalFootprintOverlap(a, b) {
        return area == 0 ? .separated : .overlaps(areaMm2: area)
    }
    guard isConvexRing(a.outer.vertices), isConvexRing(b.outer.vertices),
          (a.holes + b.holes).allSatisfy({ isConvexRing($0.vertices) }) else { return .undecidable }
    let clipped = intersectConvex(a.outer.vertices, b.outer.vertices)
    guard clipped.count >= 3 else { return .separated }
    var area = areaMm2(clipped)
    var cuts: [[Vertex]] = []
    for hole in a.holes + b.holes {
        let cut = intersectConvex(clipped, hole.vertices)
        guard cut.count >= 3 else { continue }
        cuts.append(cut)
        area -= areaMm2(cut)
    }
    guard area >= 0 else { return .undecidable }
    for i in cuts.indices {
        for j in (i + 1)..<cuts.count where areaMm2(intersectConvex(cuts[i], cuts[j])) > 0 {
            return .undecidable
        }
    }
    return area == 0 ? .separated : .overlaps(areaMm2: area)
}

private func orthogonalFootprintOverlap(_ a: Room, _ b: Room) -> Int? {
    guard let cellsA = footprintCells(a), let cellsB = footprintCells(b) else { return nil }
    var total = 0
    for left in cellsA {
        for right in cellsB {
            if let hit = left.intersection(right) { total += hit.width * hit.height }
        }
    }
    return total
}

private func footprintCells(_ room: Room) -> [AABB]? {
    guard isOrthogonal(room.outer.vertices) else { return nil }
    var cells = orthogonalRects(room.outer.vertices)
    for hole in room.holes {
        guard let cut = AABB(hole.vertices) else { return nil }
        cells = cells.flatMap { $0.subtracting(cut) }
    }
    return cells
}

private func isConvexRing(_ ring: [Vertex]) -> Bool {
    let points = normalizeRing(ring)
    guard points.count >= 3 else { return false }
    var sign = 0
    for i in points.indices {
        let a = points[i]
        let b = points[(i + 1) % points.count]
        let c = points[(i + 2) % points.count]
        let cross = (b.xMm - a.xMm) * (c.yMm - a.yMm) - (b.yMm - a.yMm) * (c.xMm - a.xMm)
        guard cross != 0 else { continue }
        let direction = cross > 0 ? 1 : -1
        if sign == 0 { sign = direction } else if direction != sign { return false }
    }
    return true
}
