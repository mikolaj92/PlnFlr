public enum FootprintDecision: Equatable, Sendable {
    case separated
    case overlaps(areaMm2: Int)
    case undecidable
}

public func footprintOverlap(_ a: Room, _ b: Room) -> FootprintDecision {
    if isOrthogonal(a.outer.vertices), isOrthogonal(b.outer.vertices) {
        return rectilinearFootprintOverlap(a, b)
    }
    guard isConvexRing(a.outer.vertices), isConvexRing(b.outer.vertices) else { return .undecidable }
    let clipped = intersectConvex(a.outer.vertices, b.outer.vertices)
    var area = areaMm2(clipped)
    guard area > 0 else { return .separated }
    for hole in a.holes + b.holes {
        guard isConvexRing(hole.vertices) else { return .undecidable }
        area -= areaMm2(intersectConvex(clipped, hole.vertices))
    }
    guard area > 0 else { return .separated }
    return .overlaps(areaMm2: area)
}

private func rectilinearFootprintOverlap(_ a: Room, _ b: Room) -> FootprintDecision {
    var pieces = orthogonalRects(a.outer.vertices).flatMap { first in
        orthogonalRects(b.outer.vertices).compactMap { first.intersection($0) }
    }
    for hole in a.holes + b.holes {
        guard isOrthogonal(hole.vertices) else { return .undecidable }
        let cuts = orthogonalRects(hole.vertices)
        pieces = pieces.flatMap { piece in cuts.reduce([piece]) { acc, cut in
            acc.flatMap { $0.subtracting(cut) }
        } }
    }
    let area = pieces.reduce(0) { $0 + $1.width * $1.height }
    guard area > 0 else { return .separated }
    return .overlaps(areaMm2: area)
}

func isConvexRing(_ vertices: [Vertex]) -> Bool {
    let points = clean(vertices)
    guard points.count >= 3 else { return false }
    var sign = 0
    for i in points.indices {
        let a = points[i]
        let b = points[(i + 1) % points.count]
        let c = points[(i + 2) % points.count]
        let cross = (b.xMm - a.xMm) * (c.yMm - a.yMm) - (b.yMm - a.yMm) * (c.xMm - a.xMm)
        guard cross != 0 else { continue }
        let side = cross > 0 ? 1 : -1
        if sign == 0 { sign = side } else if sign != side { return false }
    }
    return sign != 0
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
