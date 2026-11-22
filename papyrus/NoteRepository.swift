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
}
