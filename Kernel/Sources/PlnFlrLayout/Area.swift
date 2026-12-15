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
    guard let left = footprintCells(a), let right = footprintCells(b) else {
        let aBox = footprintBounds(a.outer.vertices)
        let bBox = footprintBounds(b.outer.vertices)
        let width = min(aBox.2, bBox.2) - max(aBox.0, bBox.0)
        let height = min(aBox.3, bBox.3) - max(aBox.1, bBox.1)
        guard width > 0, height > 0 else {
            return FootprintOverlap(areaMm2: 0, isApproximate: true)
        }
        return FootprintOverlap(areaMm2: width * height, isApproximate: true)
    }
    var area = 0
    for cell in left {
        for other in right {
            if let hit = cell.intersection(other) {
                area += hit.width * hit.height
            }
        }
    }
    return FootprintOverlap(areaMm2: area, isApproximate: false)
}

private func footprintCells(_ room: Room) -> [AABB]? {
    var cells = orthogonalRects(room.outer.vertices)
    guard !cells.isEmpty else { return nil }
    for hole in room.holes {
        guard let cut = AABB(hole.vertices) else { return nil }
        var next: [AABB] = []
        for cell in cells {
            guard let hit = cell.intersection(cut) else {
                next.append(cell)
                continue
            }
            if hit.minX > cell.minX {
                next.append(AABB(minX: cell.minX, minY: cell.minY, maxX: hit.minX, maxY: cell.maxY))
            }
            if hit.maxX < cell.maxX {
                next.append(AABB(minX: hit.maxX, minY: cell.minY, maxX: cell.maxX, maxY: cell.maxY))
            }
            if hit.minY > cell.minY {
                next.append(AABB(minX: hit.minX, minY: cell.minY, maxX: hit.maxX, maxY: hit.minY))
            }
            if hit.maxY < cell.maxY {
                next.append(AABB(minX: hit.minX, minY: hit.maxY, maxX: hit.maxX, maxY: cell.maxY))
            }
        }
        cells = next
    }
    return cells
}

private func footprintBounds(_ vertices: [Vertex]) -> (Int, Int, Int, Int) {
    (
        vertices.map(\.xMm).min() ?? 0,
        vertices.map(\.yMm).min() ?? 0,
        vertices.map(\.xMm).max() ?? 0,
        vertices.map(\.yMm).max() ?? 0
    )
}
