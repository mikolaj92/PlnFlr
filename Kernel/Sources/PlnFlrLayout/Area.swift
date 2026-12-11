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

public struct RoomOverlap {
    public let areaMm2: Int
    public let isExact: Bool
}

public func footprintOverlap(_ room: Room, _ other: Room) -> RoomOverlap {
    if let cells = footprintCells(room), let otherCells = footprintCells(other) {
        var area = 0
        for cell in cells {
            for cut in otherCells {
                if let hit = cell.intersection(cut) { area += areaMm2(hit.vertices) }
            }
        }
        return RoomOverlap(areaMm2: area, isExact: true)
    }
    let box = bbox(room)
    let otherBox = bbox(other)
    let roomBox = AABB(minX: box.minX, minY: box.minY, maxX: box.maxX, maxY: box.maxY)
    let otherBoxRect = AABB(
        minX: otherBox.minX, minY: otherBox.minY, maxX: otherBox.maxX, maxY: otherBox.maxY)
    guard let hit = roomBox.intersection(otherBoxRect) else {
        return RoomOverlap(areaMm2: 0, isExact: false)
    }
    return RoomOverlap(areaMm2: areaMm2(hit.vertices), isExact: false)
}

private func footprintCells(_ room: Room) -> [AABB]? {
    guard isOrthogonal(room.outer.vertices) else { return nil }
    var cells = orthogonalRects(room.outer.vertices)
    guard !cells.isEmpty else { return nil }
    for hole in room.holes {
        guard isOrthogonal(hole.vertices), let box = AABB(hole.vertices) else { return nil }
        cells = cells.flatMap { $0.subtracting(box) }
    }
    return cells
}
