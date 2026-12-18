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
    case undecidable(first: String, second: String)

    var errorDescription: String? {
        switch self {
        case .overlap(let first, let second, let area):
            "Powierzchnie \(first) i \(second) nakładają się w rzucie o \(approximateArea(area)). Rozdziel je albo przypisz do różnych kondygnacji."
        case .undecidable(let first, let second):
            "Nie da się rozstrzygnąć przecięcia rzutów \(first) i \(second). Uprość geometrię albo przypisz pokoje do różnych kondygnacji."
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
