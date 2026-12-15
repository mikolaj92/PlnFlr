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
    case overlappingRooms(approximate: Bool)

    var errorDescription: String? {
        switch self {
        case .overlappingRooms(false):
            "Pokoje zakresu nakładają się na siebie we wspólnych współrzędnych. Rozdziel je przed obliczeniem."
        case .overlappingRooms(true):
            "Pokoje zakresu nakładają się na siebie (szacunek z prostokąta otaczającego, nie pomiar). Rozdziel je przed obliczeniem."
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
