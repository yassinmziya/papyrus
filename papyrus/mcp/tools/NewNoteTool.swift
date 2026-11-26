//
//  NewNoteTool.swift
//  papyrus
//

import MCP

nonisolated struct NewNoteTool: MCPTool {
    let noteWindowCoordinator: NoteWindowCoordinator

    let definition = Tool(
        name: "new_note",
        description: "Creates a new note in the app. Accepts optional title and body fields; if omitted, starts an empty note ready for editing.",
        inputSchema: .object([
            "type": .string("object"),
            "properties": .object([
                "title": .object([
                    "type": .string("string"),
                    "description": .string("The title to use for the new note")
                ]),
                "body": .object([
                    "type": .string("string"),
                    "description": .string("The markdown body for the new note")
                ])
            ])
        ]),
        annotations: .init(readOnlyHint: false, destructiveHint: false, idempotentHint: false)
    )

    func call(arguments: [String: Value]?) async throws -> CallTool.Result {
        let title = arguments?["title"]?.stringValue
        let body = arguments?["body"]?.stringValue ?? ""
        // Note derives its title from the first line, so a title becomes a heading.
        let markdown = title.map { "# \($0)\n\n\(body)" } ?? body

        let id = try await noteWindowCoordinator.createAndShowNote(markdown: markdown)
        return .text("Created note \(id).")
    }
}
