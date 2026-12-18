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
    case overlap(first: String, second: String, areaMm2: Int)
    case unmeasured(first: String, second: String)

    var errorDescription: String? {
        switch self {
        case .overlap(let first, let second, let areaMm2):
            "Powierzchnie \(first) i \(second) nakładają się w rzucie o \(approximateArea(areaMm2)). Utwórz wariant na różnych kondygnacjach albo zmień ich położenie. Żadna część zakresu nie została policzona."
        case .unmeasured(let first, let second):
            "Nie udało się zmierzyć przecięcia powierzchni \(first) i \(second) we wspólnych współrzędnych. Popraw obrys obu powierzchni. Żadna część zakresu nie została policzona."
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
