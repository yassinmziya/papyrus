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
import SwiftUI

class MCPServerManager {
    private let mcpServer = Server(
        name: "MyModelServer",
        version: "1.0.0",
        capabilities: .init(
            completions: .init(),
            logging: .init(),
            prompts: .init(listChanged: true),
            resources: .init(subscribe: true, listChanged: true),
            tools: .init(listChanged: true)
        )
    )
    private static let port: UInt16 = 7777
    private let httpServer: HTTPServer

    init() {
        // Must be the IPv4 loopback, not `.loopback(port:)`. That helper is an
        // IPv6-only overload, and agents connect to http://127.0.0.1 by default.
        let address = try! sockaddr_in.inet(ip4: "127.0.0.1", port: Self.port)
        self.httpServer = HTTPServer(address: address)
    }
    
    func startServer() async {
        let transport = StatelessHTTPServerTransport()
        await startMCPServer(transport: transport)
        await startHttpServer(transport: transport)
    }
    
    private func startMCPServer(transport: StatelessHTTPServerTransport) async {
        await registerTools()
        do {
            try await mcpServer.start(transport: transport)
        } catch {
            print("Failed to run MCP Server: \(error)")
        }
    }
    
    private func startHttpServer(transport: StatelessHTTPServerTransport) async {
        await setupHttpServer(transport: transport)
        do {
            try await httpServer.run()
        } catch {
            print("Failed to start HTTP Server: \(error)")
        }
        
    }
    
    private func registerTools() async {
        await mcpServer.withMethodHandler(ListTools.self) { _ in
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
        
        await mcpServer.withMethodHandler(CallTool.self) { params in
          // read params.arguments, create the note,
          // hop to the main actor to touch your SwiftUI model
          return .init(content: [.text("Created note.")])
        }
    }
    
    private func setupHttpServer(transport: StatelessHTTPServerTransport) async {
        await httpServer.appendRoute("GET /health") { _ in
            FlyingFox.HTTPResponse(statusCode: .ok, body: Data("""
                <head>
                    <title>papyrus: Healthy</title>
                </head>
                <body>
                    <h1>ok</h1>
                 </body>
            """.utf8))
        }
        
        await httpServer.appendRoute("POST /mcp") { req in
            var headers: [String: String] = [:]
            for key in req.headers.keys {
                headers[key.rawValue] = req.headers[key]
            }
            
            let mcpReq = MCP.HTTPRequest(
                method: "POST",
                headers: headers,
                body: try await req.bodyData,
                path: "/mcp"
            )
            let res = await transport.handleRequest(mcpReq)
            
            var responseHeaders = HTTPHeaders()
            for (name, value) in res.headers {
                responseHeaders[HTTPHeader(name)] = value
            }
            
            return FlyingFox.HTTPResponse(
                statusCode: HTTPStatusCode(res.statusCode, phrase: ""),
                headers: responseHeaders,
                body: res.bodyData ?? Data()
            )
        }
        
    }
}

