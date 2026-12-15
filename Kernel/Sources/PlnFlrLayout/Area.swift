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

public struct FootprintOverlap: Equatable, Sendable {
    public let areaMm2: Int
    public let isApproximate: Bool

    public init(areaMm2: Int, isApproximate: Bool) {
        self.areaMm2 = areaMm2
        self.isApproximate = isApproximate
    }
}

public func footprintOverlap(_ a: Room, _ b: Room) -> FootprintOverlap {
    guard let area = measuredFootprintOverlap(a, b) else {
        return FootprintOverlap(areaMm2: 0, isApproximate: true)
    }
    return FootprintOverlap(areaMm2: area, isApproximate: false)
}

private func measuredFootprintOverlap(_ a: Room, _ b: Room) -> Int? {
    if let left = footprintCells(a), let right = footprintCells(b) {
        var area = 0
        for cell in left {
            for other in right {
                if let hit = cell.intersection(other) {
                    area += hit.width * hit.height
                }
            }
        }
        return area
    }
    for (subject, clip) in [(a.outer.vertices, b.outer.vertices), (b.outer.vertices, a.outer.vertices)] {
        guard isConvexRing(clip) else { continue }
        let clipped = intersectConvex(subject, clip)
        var area = areaMm2(clipped)
        for hole in a.holes + b.holes {
            guard isConvexRing(hole.vertices) else { return nil }
            area -= areaMm2(intersectConvex(clipped, hole.vertices))
        }
        return max(area, 0)
    }
    return nil
}

private func footprintCells(_ room: Room) -> [AABB]? {
    var cells = orthogonalRects(room.outer.vertices)
    guard !cells.isEmpty else { return nil }
    for hole in room.holes {
        guard let cut = AABB(hole.vertices) else { return nil }
        cells = cells.flatMap { $0.subtracting(cut) }
    }
    return cells
}

private func isConvexRing(_ vertices: [Vertex]) -> Bool {
    let points = normalizeRing(vertices)
    guard points.count >= 3 else { return false }
    var sign = 0
    for i in points.indices {
        let a = points[i]
        let b = points[(i + 1) % points.count]
        let c = points[(i + 2) % points.count]
        let cross = (b.xMm - a.xMm) * (c.yMm - a.yMm) - (b.yMm - a.yMm) * (c.xMm - a.xMm)
        if cross == 0 { continue }
        let turn = cross > 0 ? 1 : -1
        if sign == 0 {
            sign = turn
        } else if turn != sign {
            return false
        }
    }
    return true
}
