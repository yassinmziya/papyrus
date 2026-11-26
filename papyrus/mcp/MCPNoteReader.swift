import Foundation
import SwiftData

@MainActor
final class MCPNoteReader {
    private let context: ModelContext

    init(modelContainer: ModelContainer) {
        context = modelContainer.mainContext
    }

    func getNoteSummaries() throws -> NoteSummaries {
        let notes = try context.fetch(FetchDescriptor<Note>())
        return NoteSummaries(notes: notes.map {
            NoteSummary(id: $0.id, title: $0.title, updatedAt: $0.updatedAt)
        })
    }

    func getNoteDetail(id: UUID) throws -> NoteDetails? {
        var descriptor = FetchDescriptor<Note>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first.map {
            NoteDetails(id: $0.id, title: $0.title, markdown: $0.markdown, updatedAt: $0.updatedAt)
        }
    }
}

struct NoteSummaries: Encodable, Sendable {
    let notes: [NoteSummary]
}

struct NoteSummary: Encodable, Sendable {
    let id: Note.ID
    let title: String?
    let updatedAt: Date
}

struct NoteDetails: Encodable, Sendable {
    let id: Note.ID
    let title: String?
    let markdown: String
    let updatedAt: Date
}
