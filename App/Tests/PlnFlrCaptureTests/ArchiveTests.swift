import CustomDump
import Foundation
import PlnFlrLayout
import Testing
@testable import PlnFlrCapture

@Test func importedUsdzIsPreservedInDurableWorkspaceArchive() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: directory) }
    let storage = WorkspaceStorage(url: directory.appendingPathComponent("workspace.json"))
    let sourceUsdz = twoFloorUsdz()
    let captured = try roomFromUsdz(sourceUsdz)
    let scan = Workspace.Scan.State(
        id: UUID(),
        label: "Skan źródłowy",
        rooms: captured.rooms,
        sourceUsdz: sourceUsdz
    )
    let project = Workspace.Project.State(id: UUID(), name: "Dom", scans: [scan])
    let state = Workspace.State(projects: [project], selectedProjectID: project.id)

    try storage.save(WorkspaceArchive(state))

    let restored = try storage.load().state
    #expect(restored.projects[0].scans[0].sourceUsdz == sourceUsdz)
    #expect(restored.projects[0].scans[0].rooms == captured.rooms)
}

@Test func workspaceSaveAtomicallyReplacesArchiveGeneration() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: directory) }
    let url = directory.appendingPathComponent("workspace.json")
    let storage = WorkspaceStorage(url: url)
    let originalProject = Workspace.Project.State(id: UUID(), name: "Pierwotny dom")
    try storage.save(WorkspaceArchive(Workspace.State(projects: [originalProject], selectedProjectID: originalProject.id)))

    let originalBytes = try Data(contentsOf: url)
    let originalGeneration = try FileHandle(forReadingFrom: url)
    defer { try? originalGeneration.close() }
    let replacementProject = Workspace.Project.State(id: UUID(), name: "Zmieniony dom")
    try storage.save(WorkspaceArchive(Workspace.State(projects: [replacementProject], selectedProjectID: replacementProject.id)))

    try originalGeneration.seek(toOffset: 0)
    #expect(try originalGeneration.readToEnd() == originalBytes)
    #expect(try storage.load().projects[0].name == "Zmieniony dom")
    #expect(try Data(contentsOf: url) != originalBytes)
}

@Test func workspaceSurvivesDiskRoundTrip() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: directory) }
    let storage = WorkspaceStorage(url: directory.appendingPathComponent("workspace.json"))
    let captured = try roomFromUsdz(twoFloorUsdz())
    let storeyID = UUID(uuidString: "00000000-0000-0000-0000-000000000004")!
    let floor = Workspace.Floor.State(id: UUID(), name: "Salon", room: captured.rooms[0].room,
                                     thresholds: captured.rooms[0].thresholds, windows: captured.rooms[0].windows,
                                     storeyID: storeyID)
    let sourceUsdz = twoFloorUsdz()
    let project = Workspace.Project.State(id: UUID(), name: "Dom", scans: [
        .init(id: UUID(), label: "Parter", rooms: captured.rooms, sourceUsdz: sourceUsdz)
    ], floors: [floor], storeys: [Storey(id: storeyID, heightMm: 2700)], selectedFloorIDs: [floor.id])
    let state = Workspace.State(projects: [project], selectedProjectID: project.id)
    var persisted = state
    persisted.projects[0].planningScope = .storey("Piętro")
    try storage.save(WorkspaceArchive(persisted))
    let restored = try storage.load().state
    expectNoDifference(restored.projects, persisted.projects)
    expectNoDifference(restored.selectedProjectID, state.selectedProjectID)
    expectNoDifference(restored.projects[0].scans[0].sourceUsdz, sourceUsdz)
    #expect(restored.projects[0].planningScope == .storey("Piętro"))
    #expect(restored.projects[0].selectedFloorIDs == [floor.id])
    #expect(restored.projects[0].storeys == [Storey(id: storeyID, heightMm: 2700)])
    #expect(restored.projects[0].floors[0].storeyID == storeyID)
    #expect(restored.projects[0].geometryCorrections.isEmpty)

    var dangling = state
    dangling.projects[0].floors[0].storeyID = UUID()
    #expect(throws: MaterialInputError.invalid) { try storage.save(WorkspaceArchive(dangling)) }
    var duplicated = state
    duplicated.projects[0].storeys = [Storey(id: storeyID, heightMm: 2700), Storey(id: storeyID, heightMm: 0)]
    #expect(throws: MaterialInputError.invalid) { try storage.save(WorkspaceArchive(duplicated)) }
    var staleHistory = state
    staleHistory.projects[0].floors[0].storeyID = nil
    var historical = state.projects[0].floors[0]
    historical.storeyID = UUID()
    staleHistory.projects[0].geometryCorrections = [GeometryCorrection(
        id: UUID(), operation: .split(axis: .x, atMm: 1500), before: [], after: [FloorSnapshot(historical)]
    )]
    #expect(throws: MaterialInputError.invalid) { try storage.save(WorkspaceArchive(staleHistory)) }
    #expect(try storage.load().projects[0].floors[0].storeyID == storeyID)
}
