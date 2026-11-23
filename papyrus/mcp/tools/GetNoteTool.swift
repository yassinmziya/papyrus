//
//  GetNoteTool.swift
//  papyrus
//

import Foundation
import MCP

nonisolated struct GetNoteTool: MCPTool {
    let noteRepository: NoteRepository

    let definition = Tool(
        name: "get_note",
        description: "Returns one note's full markdown, title, and last update time. Get ids from list_notes.",
        inputSchema: .object([
            "type": .string("object"),
            "properties": .object([
                "id": .object([
                    "type": .string("string"),
                    "description": .string("The note's id, as returned by list_notes")
                ])
            ]),
            "required": .array([.string("id")])
        ]),
        annotations: .init(readOnlyHint: true, openWorldHint: false)
    )

    func call(arguments: [String: Value]?) async throws -> CallTool.Result {
        guard let idString = arguments?["id"]?.stringValue,
              let id = UUID(uuidString: idString) else {
            return .failure("A valid note id is required.")
        }
        guard let noteDetail = try await noteRepository.getNoteDetail(id: id) else {
            return .failure("No note found with id \(id).")
        }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return .text((String(decoding: try encoder.encode(noteDetail), as: UTF8.self)))
    }
}
