public enum FootprintOverlap: Equatable, Sendable {
    case separated
    case overlaps(areaMm2: Int)
    case undecidable
}

public func footprintOverlap(_ first: Room, _ second: Room) -> FootprintOverlap {
    guard let pieces = footprintPieces(first), let others = footprintPieces(second),
          let firstCuts = footprintHoles(first.holes), let secondCuts = footprintHoles(second.holes)
    else { return .undecidable }
    let cuts = firstCuts + secondCuts
    var area = 0
    for piece in pieces {
        for clip in others {
            let hit = intersectConvex(piece, clip)
            guard hit.count >= 3 else { continue }
            area += areaOutsideBoxes(hit, cuts)
        }
    }
    return area > 0 ? .overlaps(areaMm2: area) : .separated
}

private func footprintPieces(_ room: Room) -> [[Vertex]]? {
    let rects = orthogonalRects(room.outer.vertices)
    if !rects.isEmpty { return rects.map(\.vertices) }
    guard isConvexRing(room.outer.vertices) else { return nil }
    return [normalizeRing(room.outer.vertices)]
}

private func footprintHoles(_ holes: [Ring]) -> [[Vertex]]? {
    var boxes: [[Vertex]] = []
    for hole in holes {
        guard let box = AABB(hole.vertices) else { return nil }
        boxes.append(box.vertices)
    }
    return boxes
}

private func areaOutsideBoxes(_ region: [Vertex], _ boxes: [[Vertex]]) -> Int {
    var pieces = [region]
    for box in boxes {
        var next: [[Vertex]] = []
        for piece in pieces { next += piecesOutsideBox(piece, box) }
        pieces = next
    }
    return pieces.reduce(0) { $0 + areaMm2($1) }
}

private func piecesOutsideBox(_ piece: [Vertex], _ box: [Vertex]) -> [[Vertex]] {
    guard let region = boxBounds(piece), let cut = boxBounds(box) else { return [piece] }
    if cut.maxX <= region.minX || cut.minX >= region.maxX
        || cut.maxY <= region.minY || cut.minY >= region.maxY {
        return [piece]
    }
    var parts: [[Vertex]] = []
    if cut.minX > region.minX {
        parts.append(strip(from: Vertex(region.minX, region.minY), to: Vertex(cut.minX, region.maxY)))
    }
    if cut.maxX < region.maxX {
        parts.append(strip(from: Vertex(cut.maxX, region.minY), to: Vertex(region.maxX, region.maxY)))
    }
    if cut.minY > region.minY {
        parts.append(strip(from: Vertex(cut.minX, region.minY), to: Vertex(cut.maxX, cut.minY)))
    }
    if cut.maxY < region.maxY {
        parts.append(strip(from: Vertex(cut.minX, cut.maxY), to: Vertex(cut.maxX, region.maxY)))
    }
    return parts.compactMap { part in
        let clipped = intersectConvex(part, piece)
        return clipped.count >= 3 ? clipped : nil
    }
}

private func strip(from a: Vertex, to b: Vertex) -> [Vertex] {
    [a, Vertex(b.xMm, a.yMm), b, Vertex(a.xMm, b.yMm)]
}

private func boxBounds(_ vertices: [Vertex]) -> (minX: Int, minY: Int, maxX: Int, maxY: Int)? {
    guard let minX = vertices.map(\.xMm).min(), let maxX = vertices.map(\.xMm).max(),
          let minY = vertices.map(\.yMm).min(), let maxY = vertices.map(\.yMm).max(),
          maxX > minX, maxY > minY else { return nil }
    return (minX, minY, maxX, maxY)
}

private func isConvexRing(_ vertices: [Vertex]) -> Bool {
    let points = clean(vertices)
    guard points.count >= 3 else { return false }
    var sign = 0
    for i in points.indices {
        let a = points[i]
        let b = points[(i + 1) % points.count]
        let c = points[(i + 2) % points.count]
        let cross = (b.xMm - a.xMm) * (c.yMm - a.yMm) - (b.yMm - a.yMm) * (c.xMm - a.xMm)
        if cross == 0 { continue }
        if sign == 0 { sign = cross > 0 ? 1 : -1 } else if (cross > 0 ? 1 : -1) != sign { return false }
    }
    return true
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
