//
//  MCPServerManager.swift
//  papyrus
//
//  Created by Yassin Mziya on 10/31/26.
//

import Foundation
import FlyingFox
import FlyingSocks
import MCP

class MCPServerManager {

    static let shared = MCPServerManager()

    private static let port: UInt16 = 7777
    private let httpServer: HTTPServer
    private var isStarted = false

    private init() {
        // Must be the IPv4 loopback, not `.loopback(port:)`. That helper is an
        // IPv6-only overload, and agents connect to http://127.0.0.1 by default.
        let address = try! sockaddr_in.inet(ip4: "127.0.0.1", port: Self.port)
        self.httpServer = HTTPServer(address: address)
    }

    func startServer(noteRepository: NoteRepository) async {
        guard !isStarted else { return }
        isStarted = true

        let router = MCPSessionRouter {
            await Self.makeServer(noteRepository: noteRepository)
        }
        await setupRoutes(router: router)
        do {
            try await httpServer.run()
        } catch {
            print("Failed to start HTTP Server: \(error)")
        }
    }

    private nonisolated static func makeServer(noteRepository: NoteRepository) async -> Server {
        let server = Server(
            name: "papyrus",
            version: "1.0.0",
            capabilities: .init(
                completions: .init(),
                logging: .init(),
                prompts: .init(listChanged: true),
                resources: .init(subscribe: true, listChanged: true),
                tools: .init(listChanged: true)
            )
        )
        await registerTools(on: server, noteRepository: noteRepository)
        return server
    }

    private nonisolated static func registerTools(on server: Server, noteRepository: NoteRepository) async {
        await server.withMethodHandler(ListTools.self) { _ in
            let tools = [
                Tool(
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
                    ])
                )
            ]
            return .init(tools: tools)
        }

        await server.withMethodHandler(CallTool.self) { params in
            guard params.name == "new_note" else {
                return .init(content: [.text("Unknown tool: \(params.name)")], isError: true)
            }

            let title = params.arguments?["title"]?.stringValue
            let body = params.arguments?["body"]?.stringValue ?? ""
            // Note derives its title from the first line, so a title becomes a heading.
            let markdown = title.map { "# \($0)\n\n\(body)" } ?? body

            do {
                let id = try await noteRepository.create(markdown: markdown)
                return .init(content: [.text("Created note \(id).")])
            } catch {
                return .init(content: [.text("Failed to save note: \(error)")], isError: true)
            }
        }
    }

    private func setupRoutes(router: MCPSessionRouter) async {
        await httpServer.appendRoute("GET /health") { _ in
            FlyingFox.HTTPResponse(statusCode: .ok, body: Data("""
                <head>
                    <title>papyrus</title>
                </head>
                <body>
                    <h1>ok</h1>
                 </body>
            """.utf8))
        }

        for method in ["POST", "GET", "DELETE"] {
            await httpServer.appendRoute(HTTPRoute("\(method) /mcp")) { request in
                let response = await router.handle(try await Self.mcpRequest(from: request))
                return Self.flyingFoxResponse(from: response)
            }
        }
    }

    private nonisolated static func mcpRequest(from request: FlyingFox.HTTPRequest) async throws -> MCP.HTTPRequest {
        var headers: [String: String] = [:]
        for key in request.headers.keys {
            headers[key.rawValue] = request.headers[key]
        }
        let body = try await request.bodyData
        return MCP.HTTPRequest(
            method: request.method.rawValue,
            headers: headers,
            body: body.isEmpty ? nil : body,
            path: "/mcp"
        )
    }

    private nonisolated static func flyingFoxResponse(from response: MCP.HTTPResponse) -> FlyingFox.HTTPResponse {
        var headers = HTTPHeaders()
        for (name, value) in response.headers {
            headers[HTTPHeader(name)] = value
        }
        let statusCode = HTTPStatusCode(response.statusCode, phrase: "")

        if case .stream(let chunks, _) = response {
            return FlyingFox.HTTPResponse(
                statusCode: statusCode,
                headers: headers,
                body: HTTPBodySequence(from: DataStreamBytes(chunks: chunks))
            )
        }
        return FlyingFox.HTTPResponse(
            statusCode: statusCode,
            headers: headers,
            body: response.bodyData ?? Data()
        )
    }
}

/// Exposes the transport's SSE chunks as bytes so FlyingFox can stream them with chunked encoding.
private nonisolated struct DataStreamBytes: AsyncBufferedSequence {
    typealias Element = UInt8

    let chunks: AsyncThrowingStream<Data, Error>

    func makeAsyncIterator() -> Iterator {
        Iterator(base: chunks.makeAsyncIterator())
    }

    struct Iterator: AsyncBufferedIteratorProtocol {
        var base: AsyncThrowingStream<Data, Error>.AsyncIterator
        var pending = Data()

        mutating func next() async throws -> UInt8? {
            guard try await fillIfEmpty() else { return nil }
            return pending.removeFirst()
        }

        mutating func nextBuffer(suggested count: Int) async throws -> Data? {
            guard try await fillIfEmpty() else { return nil }
            let buffer = pending.prefix(count)
            pending.removeFirst(buffer.count)
            return Data(buffer)
        }

        private mutating func fillIfEmpty() async throws -> Bool {
            while pending.isEmpty {
                guard let chunk = try await base.next() else { return false }
                pending = chunk
            }
            return true
        }
    }
}
