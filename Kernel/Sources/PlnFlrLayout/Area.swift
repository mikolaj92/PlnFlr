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
    case overlaps(areaMm2: Int)
    case undecidable
}

public func footprintOverlap(_ a: Room, _ b: Room) -> FootprintDecision {
    guard let outer = overlapAreaMm2(a.outer.vertices, b.outer.vertices) else { return .undecidable }
    guard outer > 0 else { return .separated }
    for first in a.holes {
        for second in b.holes where overlapAreaMm2(first.vertices, second.vertices).map({ $0 > 0 }) == true {
            return .undecidable
        }
    }
    var area = outer
    for hole in a.holes {
        guard let cut = overlapAreaMm2(hole.vertices, b.outer.vertices) else { return .undecidable }
        area -= cut
    }
    for hole in b.holes {
        guard let cut = overlapAreaMm2(hole.vertices, a.outer.vertices) else { return .undecidable }
        area -= cut
    }
    return area > 0 ? .overlaps(areaMm2: area) : .separated
}
