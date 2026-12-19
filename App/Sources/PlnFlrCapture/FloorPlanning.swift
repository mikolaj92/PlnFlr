import Foundation
import PlnFlrLayout

public enum FloorMaterial: String, Codable, Equatable, Sendable {
    case plank
    case tile
}

public enum FloorFinish: String, Codable, Equatable, Sendable {
    case oak
    case walnut

    var previewColors: [String] {
        switch self {
        case .oak: ["#C7995E", "#AD7A45"]
        case .walnut: ["#6E4733", "#543322"]
        }
    }
}

extension Workspace.Project.State {
    func storeyID(for floor: Workspace.Floor.State) -> UUID? {
        if let assigned = floor.storeyID { return assigned }
        guard let label = floor.storey?.trimmingCharacters(in: .whitespacesAndNewlines), !label.isEmpty else { return nil }
        return storeys.first { $0.name == label }?.id
    }

    func houseFrame(_ floor: Workspace.Floor.State) throws -> Room {
        let transform = scans.first { $0.id == floor.scanID }?.transform ?? .identity
        guard transform != .identity else { return floor.room }
        func placed(_ vertices: [Vertex]) throws -> [Vertex] {
            rotatePoints(vertices, angleDeg: -transform.yawDegrees).map {
                Vertex($0.xMm + transform.xMm, $0.yMm + transform.yMm)
            }
        }
        return try Room(try placed(floor.room.outer.vertices).makeRing(), holes: floor.room.holes.map { try placed($0.vertices).makeRing() })
    }

    func placedFloors() throws -> [Workspace.Floor.State] {
        try resolvePlanningScope().map { floor in
            var placed = floor
            placed.room = try houseFrame(floor)
            return placed
        }
    }

    func validatePlanningConflicts(_ floors: [Workspace.Floor.State]) throws {
        for (index, first) in floors.enumerated() {
            let firstRoom = try houseFrame(first)
            for second in floors.dropFirst(index + 1) {
                guard !assignedStoreysDiffer(first, second) else { continue }
                switch footprintOverlap(firstRoom, try houseFrame(second)) {
                case .separated: continue
                case .overlaps(let areaMm2):
                    throw PlanningConflictError.overlap(first.name, second.name, areaMm2)
                case .undecidable:
                    throw PlanningConflictError.unmeasured(first.name, second.name)
                }
            }
        }
    }
}

extension Array where Element == Vertex {
    func makeRing() throws -> Ring {
        try Ring(self)
    }
}

private func assignedStoreysDiffer(_ first: Workspace.Floor.State, _ second: Workspace.Floor.State) -> Bool {
    guard let firstID = first.storeyID, let secondID = second.storeyID else { return false }
    return firstID != secondID
}

extension Workspace.Floor.State {
    mutating func copyMaterial(from other: Self) {
        material = other.material
        packSize = other.packSize
        groutMm = other.groutMm
        finish = other.finish
        expansionMm = other.expansionMm
        plankLengthM = other.plankLengthM
        plankWidthM = other.plankWidthM
    }

    func makePlan() throws -> LayoutPlan {
        guard let lengthValue = Decimal(string: plankLengthM), lengthValue > 0,
              let widthValue = Decimal(string: plankWidthM), widthValue > 0 else {
            throw MaterialInputError.invalid
        }
        let length = try metresToMm(plankLengthM)
        let width = try metresToMm(plankWidthM)
        guard (50...5000).contains(length), (50...5000).contains(width),
              let gap = Int(expansionMm), (0...100).contains(gap),
              let pack = Int(packSize), (1...1000).contains(pack),
              let grout = Int(groutMm), (0...20).contains(grout) else {
            throw MaterialInputError.invalid
        }
        let bounds = bbox(room)
        let side = Double(max(bounds.maxX - bounds.minX, bounds.maxY - bounds.minY))
        guard side <= 100_000,
              (side / Double(length) + 2) * (side / Double(width) + 2) <= 20_000 else {
            throw MaterialInputError.tooManyPieces
        }
        let zone: Zone = material == .plank
            ? .init(kind: .plank, plank: .init(lengthMm: length, widthMm: width, boardsPerPack: pack))
            : .init(kind: .tile, tile: .init(lengthMm: length, widthMm: width, groutMm: grout, tilesPerPack: pack))
        var plan = try layoutFloor(room,
            zones: [zone],
            rules: .init(expansionMm: gap), windows: windows)
        plan.thresholds = thresholds
        return plan
    }
}
