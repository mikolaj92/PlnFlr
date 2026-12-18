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
    if let area = measuredFootprintOverlap(a, b) {
        return FootprintOverlap(areaMm2: area, isApproximate: false)
    }
    return FootprintOverlap(areaMm2: boundingFootprintOverlap(a, b), isApproximate: true)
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
    guard isConvexRing(a.outer.vertices), isConvexRing(b.outer.vertices) else { return nil }
    let clipped = intersectConvex(a.outer.vertices, b.outer.vertices)
    var area = areaMm2(clipped)
    for hole in a.holes + b.holes {
        guard isConvexRing(hole.vertices) else { return nil }
        area -= areaMm2(intersectConvex(clipped, hole.vertices))
    }
    return max(area, 0)
}

private func footprintCells(_ room: Room) -> [AABB]? {
    var cells = orthogonalRects(room.outer.vertices)
    guard !cells.isEmpty else { return nil }
    for hole in room.holes {
        let cuts = orthogonalRects(hole.vertices)
        guard !cuts.isEmpty else { return nil }
        for cut in cuts {
            cells = cells.flatMap { $0.subtracting(cut) }
        }
    }
    return cells
}

private func boundingFootprintOverlap(_ a: Room, _ b: Room) -> Int {
    guard let left = boundingBox(a.outer.vertices), let right = boundingBox(b.outer.vertices) else { return 0 }
    let width = min(left.maxX, right.maxX) - max(left.minX, right.minX)
    let height = min(left.maxY, right.maxY) - max(left.minY, right.minY)
    return width > 0 && height > 0 ? width * height : 0
}

private func boundingBox(_ vertices: [Vertex]) -> (minX: Int, minY: Int, maxX: Int, maxY: Int)? {
    guard let minX = vertices.map(\.xMm).min(), let maxX = vertices.map(\.xMm).max(),
          let minY = vertices.map(\.yMm).min(), let maxY = vertices.map(\.yMm).max() else { return nil }
    return (minX, minY, maxX, maxY)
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
