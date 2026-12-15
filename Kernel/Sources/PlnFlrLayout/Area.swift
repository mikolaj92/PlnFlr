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

public struct FootprintOverlap {
    public var areaMm2: Int
    public var isApproximate: Bool

    public init(areaMm2: Int, isApproximate: Bool) {
        self.areaMm2 = areaMm2
        self.isApproximate = isApproximate
    }
}

public func footprintOverlap(_ a: Room, _ b: Room) -> FootprintOverlap {
    let left = footprintPieces(a)
    let right = footprintPieces(b)
    var overlap = 0
    for subject in right.rings {
        for window in left.rings {
            overlap += areaMm2(intersectConvex(subject, window))
        }
    }
    return FootprintOverlap(
        areaMm2: overlap,
        isApproximate: left.isApproximate || right.isApproximate
    )
}

private func footprintPieces(_ room: Room) -> (rings: [[Vertex]], isApproximate: Bool) {
    var isApproximate = false
    var rings: [[Vertex]]
    let cells = orthogonalRects(room.outer.vertices)
    if !cells.isEmpty {
        rings = cells.map(\.vertices)
    } else if isConvex(room.outer.vertices) {
        rings = [normalizeRing(room.outer.vertices)]
    } else {
        isApproximate = true
        rings = fanRings(room.outer.vertices)
    }
    for hole in room.holes {
        let cuts = orthogonalRects(hole.vertices)
        if cuts.isEmpty {
            isApproximate = true
            continue
        }
        rings = rings.flatMap { ring in cuts.flatMap { cut in splitRing(ring, by: cut, isApproximate: &isApproximate) } }
    }
    return (rings, isApproximate)
}

private func splitRing(_ ring: [Vertex], by cut: AABB, isApproximate: inout Bool) -> [[Vertex]] {
    guard let piece = AABB(ring) else {
        isApproximate = true
        return [ring]
    }
    return piece.subtracting(cut).map(\.vertices)
}

private func fanRings(_ vertices: [Vertex]) -> [[Vertex]] {
    let ring = normalizeRing(vertices)
    guard ring.count >= 3 else { return [] }
    return (0..<ring.count).map { i in [ring[i], ring[(i + 1) % ring.count], ring[(i + 2) % ring.count]] }
}
