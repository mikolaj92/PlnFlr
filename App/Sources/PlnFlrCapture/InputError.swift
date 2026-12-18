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
    case overlap(roomA: String, roomB: String, areaMm2: Int)
    case unmeasured(roomA: String, roomB: String)

    var errorDescription: String? {
        switch self {
        case .overlap(let first, let second, let mm2):
            "Pokoje \(first) i \(second) nakładają się w tych samych współrzędnych: przecięcie \(approximateArea(mm2)). Przesuń geometrię albo przypisz pokoje do różnych kondygnacji."
        case .unmeasured(let first, let second):
            "Nie da się zmierzyć przecięcia pokoi \(first) i \(second) — kształt nie jest wypukły. Uprość obrys albo przypisz pokoje do różnych kondygnacji."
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
