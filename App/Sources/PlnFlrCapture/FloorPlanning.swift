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

enum PlanningConflictError: LocalizedError {
    case overlap(first: String, second: String, areaMm2: Int, sharedFrame: Bool)
    case unmeasured(first: String, second: String, sharedFrame: Bool)

    var errorDescription: String? {
        switch self {
        case .overlap(let first, let second, let areaMm2, let sharedFrame):
            "Powierzchnie \(first) i \(second) nakładają się na \(approximateArea(areaMm2)). Wynik zakresu nie został policzony. \(frameNote(sharedFrame))"
        case .unmeasured(let first, let second, let sharedFrame):
            "Nie zmierzono przecięcia \(first) i \(second): obrys nie jest prostokątny ani wypukły. Wynik zakresu nie został policzony. \(frameNote(sharedFrame))"
        }
    }

    private func frameNote(_ sharedFrame: Bool) -> String {
        sharedFrame ? "" : "Pokoje pochodzą z różnych skanów albo bez skanu, więc ich współrzędne nie są potwierdzone jako wspólne."
    }
}

extension Workspace.Project.State {
    func footprint(of floor: Workspace.Floor.State) -> Room {
        guard let scanID = floor.scanID,
              let scan = scans.first(where: { $0.id == scanID }),
              scan.transform != .identity else { return floor.room }
        let transform = scan.transform
        func project(_ vertices: [Vertex]) -> [Vertex] {
            rotatePoints(vertices, angleDeg: -transform.yawDegrees)
                .map { Vertex($0.xMm + transform.xMm, $0.yMm + transform.yMm) }
        }
        guard let outer = try? Ring(project(floor.room.outer.vertices)) else { return floor.room }
        let holes: [Ring] = floor.room.holes.compactMap { try? Ring(project($0.vertices)) }
        return Room(outer, holes: holes)
    }

    func planningFootprints() -> [Workspace.Floor.State] {
        ((try? resolvePlanningScope()) ?? []).map { floor in
            var projected = floor
            projected.room = footprint(of: floor)
            return projected
        }
    }

    func validatePlanningConflicts(_ floors: [Workspace.Floor.State]) throws {
        guard floors.count > 1 else { return }
        for i in floors.indices {
            for j in floors.index(after: i)..<floors.count {
                let first = floors[i]
                let second = floors[j]
                if let firstStorey = first.storeyID, let secondStorey = second.storeyID,
                   firstStorey != secondStorey { continue }
                let sharedFrame = first.scanID != nil && first.scanID == second.scanID
                switch footprintOverlap(footprint(of: first), footprint(of: second)) {
                case .separated:
                    continue
                case .overlaps(let areaMm2):
                    throw PlanningConflictError.overlap(
                        first: first.name, second: second.name, areaMm2: areaMm2, sharedFrame: sharedFrame)
                case .unmeasured:
                    throw PlanningConflictError.unmeasured(
                        first: first.name, second: second.name, sharedFrame: sharedFrame)
                }
            }
        }
    }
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
