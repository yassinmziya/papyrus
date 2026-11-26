//
//  UpdateNoteTool.swift
//  papyrus
//

import Foundation
import MCP

nonisolated struct UpdateNoteTool: MCPTool {
    let noteRepository: NoteRepository
    let noteReader: MCPNoteReader

    let definition = Tool(
        name: "update_note",
        description: "Replaces a note's full markdown and returns the updated note. Get the note's current markdown with get_note before editing.",
        inputSchema: .object([
            "type": .string("object"),
            "properties": .object([
                "id": .object([
                    "type": .string("string"),
                    "description": .string("The note's id, as returned by list_notes")
                ]),
                "markdown": .object([
                    "type": .string("string"),
                    "description": .string("The note's complete replacement markdown")
                ])
            ]),
            "required": .array([.string("id"), .string("markdown")])
        ]),
        annotations: .init(readOnlyHint: false, destructiveHint: true, idempotentHint: true)
    )

    func call(arguments: [String: Value]?) async throws -> CallTool.Result {
        guard let idString = arguments?["id"]?.stringValue,
              let id = UUID(uuidString: idString) else {
            return .failure("A valid note id is required.")
        }
        guard let markdown = arguments?["markdown"]?.stringValue else {
            return .failure("Markdown is required.")
        }
        let noteDetail: NoteDetails
        do {
            noteDetail = try await updateAndReadNote(id: id, markdown: markdown)
        } catch NoteRepositoryError.noteNotFound(let missingID) {
            return .failure("No note found with id \(missingID).")
        }

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return .text(String(decoding: try encoder.encode(noteDetail), as: UTF8.self))
    }

    @MainActor
    private func updateAndReadNote(id: UUID, markdown: String) throws -> NoteDetails {
        try noteRepository.updateNote(id: id, markdown: markdown)
        guard let detail = try noteReader.getNoteDetail(id: id) else {
            throw NoteRepositoryError.noteNotFound(id)
        }
        return detail
    }
}
