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
    
    func getNoteIDs() throws -> [UUID] {
        try context.fetch(FetchDescriptor<Note>()).map(\.id)
    }

    func updateNote(id: UUID, markdown: String) throws {
        let predicate: Predicate<Note> = #Predicate {
            $0.id == id
        }
        let fetchDescriptor = FetchDescriptor<Note>(predicate: predicate)
        guard let note = try context.fetch(fetchDescriptor).first else {
            throw NoteRepositoryError.noteNotFound(id)
        }

        updateNote(note, markdown: markdown)
        try context.save()
    }

    func updateNote(_ note: Note, markdown: String) {
        note.updateMarkdown(markdown)
    }

    func deleteNote(_ note: Note) {
        context.delete(note)
    }

    func updateFrame(_ note: Note, frameDescriptor: String) {
        note.frameDescriptor = frameDescriptor
    }
}

enum NoteRepositoryError: LocalizedError {
    case noteNotFound(UUID)

    var errorDescription: String? {
        switch self {
        case .noteNotFound(let id):
            return "No note found with id \(id)."
        }
    }
}
