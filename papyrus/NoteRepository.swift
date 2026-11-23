//
//  NoteRepository.swift
//  papyrus
//

import Foundation
import SwiftData

@MainActor
final class NoteRepository {
    private let context: ModelContext

    init(modelContainer: ModelContainer) {
        context = modelContainer.mainContext
    }

    // Returns the ID because a `Note` can't leave the main actor.
    func create(markdown: String = "") throws -> UUID {
        let note = Note(markdown: markdown)
        context.insert(note)
        try context.save()
        return note.id
    }
    
    func getNoteSummaries() throws -> NoteSummaries {
        let fetchDescriptor = FetchDescriptor<Note>()
        let notes = try context.fetch(fetchDescriptor)
        return NoteSummaries(notes: notes.map({
            NoteSummary(id: $0.id, title: $0.title, updatedAt: $0.updatedAt)
        }))
    }
    
    func getNoteDetail(id: UUID) throws -> NoteDetails? {
        let predicate: Predicate<Note> = #Predicate {
            $0.id == id
        }
        let fetchDescriptor = FetchDescriptor<Note>(predicate: predicate)
        let noteDetail = try context.fetch(fetchDescriptor).first.map {
            NoteDetails(id: $0.id, title: $0.title, markdown: $0.markdown, updatedAt: $0.updatedAt)
        }
        return noteDetail
    }

    func updateNote(id: UUID, markdown: String) throws -> NoteDetails? {
        let predicate: Predicate<Note> = #Predicate {
            $0.id == id
        }
        let fetchDescriptor = FetchDescriptor<Note>(predicate: predicate)
        guard let note = try context.fetch(fetchDescriptor).first else {
            return nil
        }

        note.updateMarkdown(markdown)
        try context.save()
        return NoteDetails(id: note.id, title: note.title, markdown: note.markdown, updatedAt: note.updatedAt)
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
