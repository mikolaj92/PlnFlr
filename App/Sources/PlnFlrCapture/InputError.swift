import Foundation

enum PlanningScopeError: LocalizedError {
    case unselected, empty, missing

    var errorDescription: String? {
        switch self {
        case .unselected: "Wybierz pokój, kondygnację lub dom. Zaznaczenie geometrii nie zmienia zakresu."
        case .empty: "Zakres nie zawiera powierzchni. Sprawdź przypisania pokoi."
        case .missing: "Powierzchnia zakresu już nie istnieje. Wybierz zakres ponownie."
        }
    }
}

enum PlanningConflictError: LocalizedError {
    case overlappingRooms(first: String, second: String, overlapMm2: Int, approximate: Bool)

    var errorDescription: String? {
        switch self {
        case .overlappingRooms(let first, let second, let overlapMm2, let approximate):
            let note = approximate ? "Szacunek z zarysu zewnętrznego." : ""
            return "Pokoi „\(first)” i „\(second)” przecinają się na \(approximateArea(overlapMm2)) w tych samych współrzędnych. Przesuń pokoje albo przypisz je do różnych kondygnacji. \(note)"
        }
    }
}

enum ManualRoomError: Error {
    case invalidDimensions
}

enum MaterialInputError: LocalizedError, Equatable {
    case invalid
    case tooManyPieces
    var errorDescription: String? {
        switch self {
        case .invalid: "Sprawdź materiał: długość i szerokość 0,05–5 m, dylatacja 0–100 mm, fuga 0–20 mm, paczka 1–1000 sztuk."
        case .tooManyPieces: "Plan przekracza lokalny limit 20 000 elementów. Podziel powierzchnię lub wybierz większy materiał."
        }
    }
}
