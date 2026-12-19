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
    case overlap(String, String, Int)
    case unmeasured(String, String)

    var errorDescription: String? {
        switch self {
        case let .overlap(first, second, areaMm2):
            "Powierzchnie \(first) i \(second) przecinają się na \(approximateArea(areaMm2)) w tych samych współrzędnych. Przesuń jedną z nich albo przypisz do różnych kondygnacji."
        case let .unmeasured(first, second):
            "Nie da się zmierzyć przecięcia powierzchni \(first) i \(second): kształt wykracza poza prostą protekę pomiaru. Uprość rzut obu powierzchni i sprawdź go ręcznie — wynik nie został policzony."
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
