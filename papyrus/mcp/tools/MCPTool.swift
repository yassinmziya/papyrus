//
//  MCPTool.swift
//  papyrus
//

import MCP

nonisolated protocol MCPTool: Sendable {
    var definition: Tool { get }
    func call(arguments: [String: Value]?) async throws -> CallTool.Result
}

nonisolated extension CallTool.Result {
    static func text(_ text: String) -> Self {
        .init(content: [.text(text: text, annotations: nil, _meta: nil)])
    }

    static func failure(_ message: String) -> Self {
        .init(content: [.text(text: message, annotations: nil, _meta: nil)], isError: true)
    }
}
