import Foundation

public enum FurnitureRotation {
    public static func normalized(_ degrees: Int) -> Int {
        ((degrees % 360) + 360) % 360
    }
}

public struct FurnitureEdit: Codable, Equatable, Sendable, Identifiable {
    public let id: UUID
    public let itemID: UUID
    public let before: FurnitureItem
    public let after: FurnitureItem

    public init(id: UUID, itemID: UUID, before: FurnitureItem, after: FurnitureItem) {
        self.id = id
        self.itemID = itemID
        var restoredBefore = before
        var restoredAfter = after
        restoredBefore.rotationDegrees = FurnitureRotation.normalized(before.rotationDegrees)
        restoredAfter.rotationDegrees = FurnitureRotation.normalized(after.rotationDegrees)
        self.before = restoredBefore
        self.after = restoredAfter
    }
}

public struct FurnitureDraft: Equatable, Sendable {
    public var itemID: UUID
    public var name: String
    public var size: ScenePoint
    public var origin: ScenePoint
    public var rotationDegrees: Int
    public var roomID: UUID?
    public var state: RecordState
    public var provenance: String?

    public init(
        itemID: UUID = UUID(),
        name: String,
        size: ScenePoint,
        origin: ScenePoint,
        rotationDegrees: Int = 0,
        roomID: UUID? = nil,
        state: RecordState,
        provenance: String? = nil
    ) {
        self.itemID = itemID
        self.name = name
        self.size = size
        self.origin = origin
        self.rotationDegrees = rotationDegrees
        self.roomID = roomID
        self.state = state
        self.provenance = provenance
    }

    public func validatedItem(roomIDs: Set<UUID>) throws -> FurnitureItem {
        let label = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !label.isEmpty else { throw ValidationError(message: "Podaj nazwę mebla.") }
        guard size.xMm > 0, size.yMm > 0, size.zMm > 0 else {
            throw ValidationError(message: "Wymiary mebla muszą być dodatnimi liczbami całkowitymi w milimetrach.")
        }
        if let roomID, !roomIDs.contains(roomID) {
            throw ValidationError(message: "Pokój przypisania nie istnieje na mapie projektu.")
        }
        return FurnitureItem(id: itemID, name: label, size: size, origin: origin, state: state,
                             roomID: roomID, rotationDegrees: FurnitureRotation.normalized(rotationDegrees),
                             provenance: provenance)
    }

    private struct ValidationError: LocalizedError {
        let message: String
        var errorDescription: String? { message }
    }
}

enum FurnitureEditingError: LocalizedError {
    case duplicateItemID

    var errorDescription: String? { "Taki identyfikator mebla już istnieje w projekcie." }
}