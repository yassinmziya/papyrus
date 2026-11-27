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
            _ = try createAndShowNote(markdown: """
                # Welcome to Papyrus

                Papyrus is a Markdown-native note app for your Mac. Write and format notes in Markdown, then connect an AI assistant to create, read, and update them alongside you.

                ## Connect an AI assistant

                Keep Papyrus open, then add an MCP server in your assistant's settings:

                - Name: `papyrus`
                - Transport: Streamable HTTP
                - URL: `http://127.0.0.1:7777/mcp`

                Reconnect your assistant and ask it to create a note.
                """)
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
