import Foundation

public struct FurnitureEdit: Codable, Equatable, Sendable, Identifiable {
    public let id: UUID
    public let itemID: UUID
    public let before: FurnitureItem
    public let after: FurnitureItem

    public init(id: UUID, itemID: UUID, before: FurnitureItem, after: FurnitureItem) {
        self.id = id
        self.itemID = itemID
        self.before = before
        self.after = after
    }
}

public struct FurnitureDraft: Identifiable, Equatable, Sendable {
    public var id = UUID()
    public var itemID: UUID?
    public var name = ""
    public var size = ScenePoint(xMm: 0, yMm: 0, zMm: 0)
    public var origin = ScenePoint(xMm: 0, yMm: 0, zMm: 0)
    public var state: RecordState?
    public var roomID: UUID?
    public var yawDegrees = 0
    public var provenance = ""

    public init() {}

    public func validatedItem(id: UUID) throws -> FurnitureItem {
        let label = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !label.isEmpty else { throw ValidationError(message: "Podaj nazwę mebla.") }
        for axis in [size.xMm, size.yMm, size.zMm] where axis < 1 || axis > 100_000 {
            throw ValidationError(message: "Wymiary mebla muszą być od 1 do 100000 mm.")
        }
        guard let state else { throw ValidationError(message: "Wybierz stan mebla.") }
        let source = provenance.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !source.isEmpty else { throw ValidationError(message: "Podaj pochodzenie mebla.") }
        return FurnitureItem(id: id, name: label, size: size, origin: origin, state: state,
                             provenance: source, roomID: roomID, yawDegrees: yawDegrees)
    }

    private struct ValidationError: LocalizedError {
        let message: String
        var errorDescription: String? { message }
    }
}