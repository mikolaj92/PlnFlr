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
    let holes = a.holes + b.holes
    guard isConvexRing(a.outer.vertices), isConvexRing(b.outer.vertices) else { return .undecidable }
    for hole in holes where !isConvexRing(hole.vertices) { return .undecidable }
    for i in holes.indices {
        for j in (i + 1)..<holes.count
        where areaMm2(intersectConvex(holes[i].vertices, holes[j].vertices)) > 0 {
            return .undecidable
        }
    }
    let clipped = intersectConvex(a.outer.vertices, b.outer.vertices)
    var area = areaMm2(clipped)
    guard area > 0 else { return .separated }
    for hole in holes {
        area -= areaMm2(intersectConvex(clipped, hole.vertices))
    }
    return area > 0 ? .overlaps(areaMm2: area) : .separated
}

private func isConvexRing(_ vertices: [Vertex]) -> Bool {
    let points = clean(vertices)
    guard points.count >= 3, abs(signedAreaMm2(points)) > 0 else { return false }
    var sign = 0
    for i in points.indices {
        let a = points[i]
        let b = points[(i + 1) % points.count]
        let c = points[(i + 2) % points.count]
        let cross = (b.xMm - a.xMm) * (c.yMm - a.yMm) - (b.yMm - a.yMm) * (c.xMm - a.xMm)
        guard cross != 0 else { continue }
        let direction = cross > 0 ? 1 : -1
        if sign == 0 { sign = direction } else if sign != direction { return false }
    }
    return true
}
