import Foundation

public struct FurnitureDraft: Equatable, Sendable, Identifiable {
    public var id: UUID?
    public var name: String
    public var sizeMm: ScenePoint
    public var originMm: ScenePoint
    public var yawDegrees: Int
    public var state: RecordState
    public var hidden: Bool
    public var roomID: UUID?
    public var provenance: String

    public init(
        id: UUID? = nil,
        name: String,
        sizeMm: ScenePoint,
        originMm: ScenePoint,
        yawDegrees: Int = 0,
        state: RecordState = .planned,
        hidden: Bool = false,
        roomID: UUID? = nil,
        provenance: String
    ) {
        self.id = id
        self.name = name
        self.sizeMm = sizeMm
        self.originMm = originMm
        self.yawDegrees = yawDegrees
        self.state = state
        self.hidden = hidden
        self.roomID = roomID
        self.provenance = provenance
    }

    public func item(id: UUID) throws -> FurnitureItem {
        let label = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !label.isEmpty else { throw FurnitureEditingError.emptyName }
        guard [sizeMm.xMm, sizeMm.yMm, sizeMm.zMm].allSatisfy({ (1...FurnitureEditing.maximumMm).contains($0) }) else {
            throw FurnitureEditingError.invalidSize
        }
        let origin = provenance.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !origin.isEmpty else { throw FurnitureEditingError.emptyProvenance }
        return FurnitureItem(
            id: id, name: label, size: sizeMm, origin: originMm,
            state: state, hidden: hidden, provenance: origin,
            roomID: roomID, yawDegrees: yawDegrees
        )
    }
}

public enum FurnitureEditingError: LocalizedError {
    case emptyName
    case invalidSize
    case emptyProvenance
    case duplicateID
    case invalid

    public var errorDescription: String? {
        switch self {
        case .emptyName: "Podaj nazwę mebla."
        case .invalidSize: "Wymiary mebla muszą być dodatnią liczbą całkowitą milimetrów."
        case .emptyProvenance: "Podaj pochodzenie mebla."
        case .duplicateID: "Meblu o tym identyfikatorze już istnieje."
        case .invalid: "Meble w projekcie są nieprawidłowe."
        }
    }
}

public struct FurnitureEdit: Codable, Equatable, Sendable, Identifiable {
    public enum Operation: String, Codable, Sendable {
        case moved
        case hiddenChanged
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

public enum FurnitureEditing {
    public static let maximumMm = 100_000

    public static func normalizeYaw(_ yawDegrees: Int) -> Int {
        ((yawDegrees % 360) + 360) % 360
    }

    public static func moved(_ item: FurnitureItem, to origin: ScenePoint) -> FurnitureItem {
        var next = item
        next.origin = origin
        return next
    }

    public static func hidden(_ item: FurnitureItem) -> FurnitureItem {
        var next = item
        next.hidden = true
        return next
    }

    public static func record(
        id: UUID,
        operation: FurnitureEdit.Operation,
        before: FurnitureItem,
        after: FurnitureItem
    ) -> FurnitureEdit? {
        guard before.id == after.id, before != after else { return nil }
        return FurnitureEdit(id: id, itemID: before.id, operation: operation, before: before, after: after)
    }

    public static func undoable(
        in furniture: [FurnitureItem],
        edits: [FurnitureEdit],
        undoneIDs: [UUID]
    ) -> FurnitureEdit? {
        edits.last { edit in
            !undoneIDs.contains(edit.id)
                && furniture.contains { $0.id == edit.itemID && $0 == edit.after }
        }
    }

    public static func validate(furniture: [FurnitureItem], edits: [FurnitureEdit], undoneIDs: [UUID]) throws {
        guard Set(furniture.map(\.id)).count == furniture.count else { throw FurnitureEditingError.invalid }
        for item in furniture + edits.map(\.before) + edits.map(\.after) {
            guard !item.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  [item.size.xMm, item.size.yMm, item.size.zMm].allSatisfy({ (1...maximumMm).contains($0) }),
                  item.yawDegrees == normalizeYaw(item.yawDegrees) else { throw FurnitureEditingError.invalid }
        }
        guard Set(edits.map(\.id)).count == edits.count else { throw FurnitureEditingError.invalid }
        for edit in edits {
            guard edit.before.id == edit.itemID,
                  edit.after.id == edit.itemID,
                  edit.before != edit.after,
                  normalizeYaw(edit.before.yawDegrees) == edit.before.yawDegrees,
                  normalizeYaw(edit.after.yawDegrees) == edit.after.yawDegrees else { throw FurnitureEditingError.invalid }
        }
        guard Set(undoneIDs).isSubset(of: Set(edits.map(\.id))) else { throw FurnitureEditingError.invalid }
    }
}
