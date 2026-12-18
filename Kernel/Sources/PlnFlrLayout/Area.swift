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
    let holesA = a.holes.map { clean($0.vertices) }
    let holesB = b.holes.map { clean($0.vertices) }
    guard isOrthogonal(outerA), isOrthogonal(outerB),
          holesA.allSatisfy(isOrthogonal), holesB.allSatisfy(isOrthogonal) else {
        return FootprintOverlap(
            areaMm2: clippedFootprintOverlap(outerA, outerB, holesA, holesB),
            isApproximate: true
        )
    }
    return FootprintOverlap(
        areaMm2: measuredFootprintOverlap(outerA, outerB, holesA, holesB),
        isApproximate: false
    )
}

private func measuredFootprintOverlap(
    _ outerA: [Vertex], _ outerB: [Vertex], _ holesA: [[Vertex]], _ holesB: [[Vertex]]
) -> Int {
    let xs = Array(Set(
        outerA.map(\.xMm) + outerB.map(\.xMm) + holesA.flatMap { $0.map(\.xMm) } + holesB.flatMap { $0.map(\.xMm) }
    )).sorted()
    let ys = Array(Set(
        outerA.map(\.yMm) + outerB.map(\.yMm) + holesA.flatMap { $0.map(\.yMm) } + holesB.flatMap { $0.map(\.yMm) }
    )).sorted()
    guard xs.count >= 2, ys.count >= 2 else { return 0 }
    var total = 0
    for i in 0..<(xs.count - 1) {
        let cx = Double(xs[i]) + Double(xs[i + 1] - xs[i]) / 2
        for j in 0..<(ys.count - 1) {
            let cy = Double(ys[j]) + Double(ys[j + 1] - ys[j]) / 2
            let point = (cx, cy)
            guard pointInRing(point, outerA), pointInRing(point, outerB),
                  !holesA.contains(where: { pointInRing(point, $0) }),
                  !holesB.contains(where: { pointInRing(point, $0) }) else { continue }
            total += (xs[i + 1] - xs[i]) * (ys[j + 1] - ys[j])
        }
    }
    return total
}

private func clippedFootprintOverlap(
    _ outerA: [Vertex], _ outerB: [Vertex], _ holesA: [[Vertex]], _ holesB: [[Vertex]]
) -> Int {
    var total = areaMm2(intersectConvex(outerA, outerB))
    for hole in holesA { total -= areaMm2(intersectConvex(hole, outerB)) }
    for hole in holesB { total -= areaMm2(intersectConvex(hole, outerA)) }
    for hole in holesA {
        for other in holesB { total += areaMm2(intersectConvex(hole, other)) }
    }
    return max(0, total)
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
