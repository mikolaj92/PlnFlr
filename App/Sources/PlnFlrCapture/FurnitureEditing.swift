import Foundation

public enum FurnitureRotation {
    public static func normalized(_ degrees: Int) -> Int {
        ((degrees % 360) + 360) % 360
    }
}

public struct FurnitureEdit: Codable, Equatable, Sendable, Identifiable {
    public enum Operation: String, Codable, Sendable {
        case move
        case hide
    }

    public let id: UUID
    public let itemID: UUID
    public let operation: Operation
    public let before: FurnitureItem
    public let after: FurnitureItem

    public init(id: UUID, itemID: UUID, operation: Operation, before: FurnitureItem, after: FurnitureItem) {
        self.id = id
        self.itemID = itemID
        self.operation = operation
        self.before = before
        self.after = after
    }
}

public struct FurnitureDraft: Equatable, Sendable {
    public var name: String
    public var sizeMm: ScenePoint
    public var originMm: ScenePoint
    public var yawDegrees: Int
    public var state: RecordState?
    public var provenance: String?
    public var roomID: UUID?

    public init(
        name: String = "",
        sizeMm: ScenePoint = ScenePoint(xMm: 0, yMm: 0, zMm: 0),
        originMm: ScenePoint = ScenePoint(xMm: 0, yMm: 0, zMm: 0),
        yawDegrees: Int = 0,
        state: RecordState? = nil,
        provenance: String? = nil,
        roomID: UUID? = nil
    ) {
        self.name = name
        self.sizeMm = sizeMm
        self.originMm = originMm
        self.yawDegrees = yawDegrees
        self.state = state
        self.provenance = provenance
        self.roomID = roomID
    }

    public func item(id: UUID) throws -> FurnitureItem {
        let label = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !label.isEmpty else { throw FurnitureEditingError.emptyName }
        guard (1...100_000).contains(sizeMm.xMm),
              (1...100_000).contains(sizeMm.yMm),
              (1...100_000).contains(sizeMm.zMm) else { throw FurnitureEditingError.invalidSize }
        guard let state else { throw FurnitureEditingError.missingState }
        let trimmed = provenance?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let source: String? = trimmed.isEmpty ? nil : trimmed
        return FurnitureItem(
            id: id,
            name: label,
            size: sizeMm,
            origin: originMm,
            state: state,
            provenance: source,
            yawDegrees: yawDegrees,
            roomID: roomID
        )
    }
}

public enum FurnitureEditingError: LocalizedError {
    case emptyName
    case invalidSize
    case missingState
    case missingItem
    case duplicateID

    public var errorDescription: String? {
        switch self {
        case .emptyName: "Podaj nazwę mebla."
        case .invalidSize: "Wymiary mebla muszą wynosić od 1 do 100 000 mm."
        case .missingState: "Wybierz stan istniejący lub planowany."
        case .missingItem: "Nie znaleziono mebla."
        case .duplicateID: "Taki identyfikator mebla już istnieje."
        }
    }
}

extension Workspace.Project.State {
    var undoableFurnitureEdit: FurnitureEdit? {
        furnitureEdits.last { edit in
            !undoneFurnitureEditIDs.contains(edit.id)
                && furniture.contains { $0.id == edit.itemID && $0 == edit.after }
        }
    }

    mutating func addFurniture(_ item: FurnitureItem) throws {
        guard !furniture.contains(where: { $0.id == item.id }) else { throw FurnitureEditingError.duplicateID }
        furniture.append(item)
        error = nil
    }

    mutating func moveFurniture(_ id: UUID, origin: ScenePoint, yawDegrees: Int) throws {
        try edit(id, .move) { item in
            item.origin = origin
            item.yawDegrees = FurnitureRotation.normalized(yawDegrees)
        }
    }

    mutating func hideFurniture(_ id: UUID) throws {
        try edit(id, .hide) { item in
            item.hidden = true
        }
    }

    mutating func undoLastFurnitureEdit() {
        guard let edit = undoableFurnitureEdit,
              let index = furniture.firstIndex(where: { $0.id == edit.itemID }),
              furniture[index] == edit.after else { return }
        furniture[index] = edit.before
        undoneFurnitureEditIDs.append(edit.id)
        error = nil
    }

    private mutating func edit(_ id: UUID, _ operation: FurnitureEdit.Operation, _ change: (inout FurnitureItem) -> Void) throws {
        guard let index = furniture.firstIndex(where: { $0.id == id }) else { throw FurnitureEditingError.missingItem }
        let before = furniture[index]
        var after = before
        change(&after)
        guard before != after else { return }
        furnitureEdits.append(FurnitureEdit(id: UUID(), itemID: id, operation: operation, before: before, after: after))
        furniture[index] = after
        error = nil
    }
}
