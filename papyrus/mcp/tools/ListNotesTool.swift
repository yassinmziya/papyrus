//
//  ListNotesTool.swift
//  papyrus
//

import Foundation
import MCP

nonisolated struct ListNotesTool: MCPTool {
    let noteRepository: NoteRepository

    let definition = Tool(
        name: "list_notes",
        description: "Lists every note with its id, title, and last update time. Use get_note with an id to read a note's full markdown.",
        inputSchema: .object([
            "type": .string("object"),
            "properties": .object([:])
        ]),
        annotations: .init(readOnlyHint: true, openWorldHint: false)
    )

    func call(arguments: [String: Value]?) async throws -> CallTool.Result {
        let summaries = try await noteRepository.getNoteSummaries()
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return .text((String(decoding: try encoder.encode(summaries), as: UTF8.self)))
    }
}
