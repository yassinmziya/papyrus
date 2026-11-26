import Foundation
import Observation

@MainActor
@Observable
final class NoteWindowCoordinator {
    private let repository: NoteRepository
    private(set) var pendingWindowIDs: [UUID] = []

    init(repository: NoteRepository) {
        self.repository = repository
    }

    func prepareInitialWindows() throws {
        let noteIDs = try repository.getNoteIDs()
        if noteIDs.isEmpty {
            _ = try createAndShowNote(markdown: "# Hello!\nThanks for using Papyrus!")
        } else {
            enqueWindowRequests(for: noteIDs)
        }
    }

    func createAndShowNote(markdown: String = "") throws -> UUID {
        let id = try repository.create(markdown: markdown)
        pendingWindowIDs.append(id)
        return id
    }
    
    func enqueWindowRequests(for noteIds: [Note.ID]) {
        pendingWindowIDs.append(contentsOf: noteIds)
    }

    func takeWindowRequests() -> [UUID] {
        let ids = pendingWindowIDs
        pendingWindowIDs.removeAll()
        return ids
    }
}
