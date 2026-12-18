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
    case overlaps
    case undecidable
}

public struct FootprintOverlap: Equatable, Sendable {
    public var decision: FootprintDecision
    public var areaMm2: Int

    public init(decision: FootprintDecision, areaMm2: Int) {
        self.decision = decision
        self.areaMm2 = areaMm2
    }
}

public func footprintOverlap(_ a: Room, _ b: Room) -> FootprintOverlap {
    if let area = orthogonalFootprintOverlap(a, b) {
        return FootprintOverlap(decision: area > 0 ? .overlaps : .separated, areaMm2: area)
    }
    guard isConvexRing(a.outer.vertices), isConvexRing(b.outer.vertices),
          (a.holes + b.holes).allSatisfy({ isConvexRing($0.vertices) }) else {
        return FootprintOverlap(decision: .undecidable, areaMm2: 0)
    }
    let clipped = intersectConvex(a.outer.vertices, b.outer.vertices)
    guard clipped.count >= 3 else { return FootprintOverlap(decision: .separated, areaMm2: 0) }
    var area = areaMm2(clipped)
    for hole in a.holes + b.holes {
        area -= areaMm2(intersectConvex(clipped, hole.vertices))
    }
    let total = max(0, area)
    return FootprintOverlap(decision: total > 0 ? .overlaps : .separated, areaMm2: total)
}

private func orthogonalFootprintOverlap(_ a: Room, _ b: Room) -> Int? {
    let rects = orthogonalRects(a.outer.vertices)
    let other = orthogonalRects(b.outer.vertices)
    guard !rects.isEmpty, !other.isEmpty else { return nil }
    var pieces: [AABB] = []
    for rect in rects {
        pieces.append(contentsOf: other.compactMap { $0.intersection(rect) })
    }
    for hole in a.holes + b.holes {
        let cuts = orthogonalRects(hole.vertices)
        guard !cuts.isEmpty else { return nil }
        pieces = pieces.flatMap { piece in
            cuts.reduce([piece]) { parts, cut in parts.flatMap { $0.subtracting(cut) } }
        }
    }
    return pieces.reduce(0) { $0 + $1.width * $1.height }
}

private func isConvexRing(_ vertices: [Vertex]) -> Bool {
    let points = normalizeRing(vertices)
    guard points.count >= 3 else { return false }
    for i in points.indices {
        let a = points[i]
        let b = points[(i + 1) % points.count]
        let c = points[(i + 2) % points.count]
        if (b.xMm - a.xMm) * (c.yMm - b.yMm) - (b.yMm - a.yMm) * (c.xMm - b.xMm) < 0 { return false }
    }
    return true
}
