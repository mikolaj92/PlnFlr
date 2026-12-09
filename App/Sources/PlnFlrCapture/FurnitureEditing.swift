import Foundation

public struct FurnitureEdit: Codable, Equatable, Sendable, Identifiable {
    public let id: UUID
    public let itemID: UUID
    public let before: FurnitureItem?
    public let after: FurnitureItem

    public init(id: UUID, itemID: UUID, before: FurnitureItem?, after: FurnitureItem) {
        self.id = id
        self.itemID = itemID
        self.before = before
        self.after = after
    }

    public var isAdd: Bool { before == nil }

    func validate() throws {
        guard itemID == after.id, after.isNormalized else { throw FurnitureInputError.invalid }
        if let before {
            guard before.id == itemID, before.isNormalized else { throw FurnitureInputError.invalid }
        }
        _ = try FurnitureItem.validated(after)
        if let before { _ = try FurnitureItem.validated(before) }
    }
}

enum FurnitureInputError: LocalizedError, Equatable {
    case invalid, missing, duplicate

    var errorDescription: String? {
        switch self {
        case .invalid: "Mebel wymaga nazwy i dodatnich wymiarów w milimetrach oraz unikalnego identyfikatora."
        case .missing: "Ten mebel nie istnieje w projekcie."
        case .duplicate: "Taki identyfikator mebla już istnieje w projekcie."
        }
    }
}

extension FurnitureItem {
    static func normalizedRotation(_ degrees: Int) -> Int {
        ((degrees % 360) + 360) % 360
    }

    var isNormalized: Bool { rotationDegrees == FurnitureItem.normalizedRotation(rotationDegrees) }

    static func validated(_ item: FurnitureItem) throws -> FurnitureItem {
        var item = item
        item.name = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
        item.rotationDegrees = normalizedRotation(item.rotationDegrees)
        guard !item.name.isEmpty, item.size.xMm > 0, item.size.yMm > 0, item.size.zMm > 0 else {
            throw FurnitureInputError.invalid
        }
        return item
    }
}

extension Workspace.Project.State {
    func isUndoable(_ edit: FurnitureEdit) -> Bool {
        guard let item = furniture.first(where: { $0.id == edit.itemID }) else { return false }
        return item == edit.after
    }

    public var canUndoFurniture: Bool {
        furnitureEdits.last(where: { !undoneFurnitureEditIDs.contains($0.id) }).map(isUndoable) ?? false
    }

    mutating func addFurniture(_ item: FurnitureItem) {
        do {
            let normalized = try FurnitureItem.validated(item)
            guard !furniture.contains(where: { $0.id == normalized.id }) else {
                throw FurnitureInputError.duplicate
            }
            furnitureEdits.append(FurnitureEdit(id: UUID(), itemID: normalized.id, before: nil, after: normalized))
            furniture.append(normalized)
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
    }

    mutating func moveFurniture(_ itemID: UUID, to origin: ScenePoint) {
        editFurniture(itemID) { $0.origin = origin }
    }

    mutating func setFurnitureHidden(_ itemID: UUID, _ hidden: Bool) {
        editFurniture(itemID) { $0.hidden = hidden }
    }

    mutating func undoFurniture() {
        guard let edit = furnitureEdits.last(where: { !undoneFurnitureEditIDs.contains($0.id) }),
              isUndoable(edit) else { return }
        if let before = edit.before {
            guard let index = furniture.firstIndex(where: { $0.id == edit.itemID }) else { return }
            furniture[index] = before.normalized
        } else {
            furniture.removeAll { $0.id == edit.itemID }
        }
        undoneFurnitureEditIDs.append(edit.id)
        error = nil
    }

    private mutating func editFurniture(_ itemID: UUID, apply: (inout FurnitureItem) -> Void) {
        guard let index = furniture.firstIndex(where: { $0.id == itemID }) else {
            error = FurnitureInputError.missing.errorDescription
            return
        }
        let before = furniture[index]
        var after = before
        apply(&after)
        guard after != before else { return }
        furniture[index] = after
        furnitureEdits.append(FurnitureEdit(id: UUID(), itemID: itemID, before: before, after: after))
        error = nil
    }
}
