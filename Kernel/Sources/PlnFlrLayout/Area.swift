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

public func footprintOverlapAreaMm2(_ a: Room, _ b: Room) -> Int {
    var area = projectedOverlapArea(a.outer.vertices, b.outer.vertices)
    for hole in a.holes {
        area -= projectedOverlapArea(hole.vertices, b.outer.vertices)
    }
    for hole in b.holes {
        area -= projectedOverlapArea(hole.vertices, a.outer.vertices)
    }
    return max(area, 0)
}

private func projectedOverlapArea(_ a: [Vertex], _ b: [Vertex]) -> Int {
    let first = orthogonalRects(a)
    let second = orthogonalRects(b)
    guard !first.isEmpty, !second.isEmpty else {
        guard let firstBox = boundingBox(a), let secondBox = boundingBox(b),
              let box = firstBox.intersection(secondBox) else { return 0 }
        return areaMm2(box.vertices)
    }
    return first.reduce(0) { total, left in
        total + second.reduce(0) { sum, right in
            sum + (left.intersection(right).map { areaMm2($0.vertices) } ?? 0)
        }
    }
}

private func boundingBox(_ vertices: [Vertex]) -> AABB? {
    let points = clean(vertices)
    guard let minX = points.map(\.xMm).min(), let maxX = points.map(\.xMm).max(),
          let minY = points.map(\.yMm).min(), let maxY = points.map(\.yMm).max(),
          maxX > minX, maxY > minY else { return nil }
    return AABB(minX: minX, minY: minY, maxX: maxX, maxY: maxY)
}
