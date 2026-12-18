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
    let outerA = clean(a.outer.vertices)
    let outerB = clean(b.outer.vertices)
    guard isOrthogonal(outerA), isOrthogonal(outerB) else {
        return FootprintOverlap(
            areaMm2: boundingBoxOverlapArea(a.outer.vertices, b.outer.vertices),
            isApproximate: true
        )
    }
    let holes = a.holes.map(\.vertices) + b.holes.map(\.vertices)
    return FootprintOverlap(
        areaMm2: orthogonalOverlapArea(outerA, outerB, holes),
        isApproximate: false
    )
}

private func boundingBoxOverlapArea(_ lhs: [Vertex], _ rhs: [Vertex]) -> Int {
    func box(_ vertices: [Vertex]) -> (minX: Int, minY: Int, maxX: Int, maxY: Int) {
        let xs = vertices.map(\.xMm)
        let ys = vertices.map(\.yMm)
        return (xs.min() ?? 0, ys.min() ?? 0, xs.max() ?? 0, ys.max() ?? 0)
    }
    let a = box(lhs)
    let b = box(rhs)
    let width = min(a.maxX, b.maxX) - max(a.minX, b.minX)
    let height = min(a.maxY, b.maxY) - max(a.minY, b.minY)
    return width > 0 && height > 0 ? width * height : 0
}

private func orthogonalOverlapArea(
    _ outerA: [Vertex], _ outerB: [Vertex], _ holes: [[Vertex]]
) -> Int {
    let xs = Array(Set(
        outerA.map(\.xMm) + outerB.map(\.xMm)
            + holes.flatMap { $0.map(\.xMm) }
    )).sorted()
    let ys = Array(Set(
        outerA.map(\.yMm) + outerB.map(\.yMm)
            + holes.flatMap { $0.map(\.yMm) }
    )).sorted()
    guard xs.count >= 2, ys.count >= 2 else { return 0 }
    var total = 0
    for i in 0..<(xs.count - 1) {
        let cx = Double(xs[i]) + Double(xs[i + 1] - xs[i]) / 2
        for j in 0..<(ys.count - 1) {
            let cy = Double(ys[j]) + Double(ys[j + 1] - ys[j]) / 2
            guard pointInRing((cx, cy), outerA), pointInRing((cx, cy), outerB),
                  !holes.contains(where: { pointInRing((cx, cy), $0) }) else { continue }
            total += (xs[i + 1] - xs[i]) * (ys[j + 1] - ys[j])
        }
    }
    return total
}

private func pointInRing(_ point: (Double, Double), _ ring: [Vertex]) -> Bool {
    guard ring.count >= 3 else { return false }
    var inside = false
    var j = ring.count - 1
    for i in 0..<ring.count {
        let xi = Double(ring[i].xMm)
        let yi = Double(ring[i].yMm)
        let xj = Double(ring[j].xMm)
        let yj = Double(ring[j].yMm)
        if (yi > point.1) != (yj > point.1),
           point.0 < (xj - xi) * (point.1 - yi) / (yj - yi) + xi {
            inside.toggle()
        }
        j = i
    }
    return inside
}
