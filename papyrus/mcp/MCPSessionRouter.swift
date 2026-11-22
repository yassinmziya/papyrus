//
//  MCPSessionRouter.swift
//  papyrus
//

import Foundation
import MCP

/// Gives each agent its own MCP `Server` and transport, keyed by the `Mcp-Session-Id` header.
actor MCPSessionRouter {

    private struct Session {
        let server: Server
        let transport: StatefulHTTPServerTransport
        var lastSeen: Date
    }

    private let makeServer: @Sendable () async -> Server
    private let idleTimeout: Duration
    private var sessions: [String: Session] = [:]
    private var sweepTask: Task<Void, Never>?

    init(idleTimeout: Duration = .seconds(60 * 60), makeServer: @escaping @Sendable () async -> Server) {
        self.idleTimeout = idleTimeout
        self.makeServer = makeServer
    }

    func handle(_ request: HTTPRequest) async -> HTTPResponse {
        if let sessionID = request.header(HTTPHeaderName.sessionID) {
            guard var session = sessions[sessionID] else {
                return .error(statusCode: 404, .invalidRequest("Not Found: Session not found or expired"))
            }
            session.lastSeen = .now
            sessions[sessionID] = session

            let response = await session.transport.handleRequest(request)
            if request.method.uppercased() == "DELETE", response.statusCode == 200 {
                await closeSession(sessionID)
            }
            return response
        }

        guard request.method.uppercased() == "POST", Self.isInitializeRequest(request.body) else {
            return .error(
                statusCode: 400,
                .invalidRequest("Bad Request: Missing \(HTTPHeaderName.sessionID) header")
            )
        }
        return await createSessionAndHandle(request)
    }

    private func createSessionAndHandle(_ request: HTTPRequest) async -> HTTPResponse {
        startSweepingIfNeeded()

        let sessionID = UUID().uuidString
        let transport = StatefulHTTPServerTransport(
            sessionIDGenerator: FixedSessionIDGenerator(sessionID: sessionID)
        )
        let server = await makeServer()

        do {
            try await server.start(transport: transport)
        } catch {
            await transport.disconnect()
            return .error(
                statusCode: 500,
                .internalError("Failed to create session: \(error.localizedDescription)")
            )
        }

        sessions[sessionID] = Session(server: server, transport: transport, lastSeen: .now)

        let response = await transport.handleRequest(request)
        if case .error = response {
            await closeSession(sessionID)
        }
        return response
    }

    private func closeSession(_ sessionID: String) async {
        guard let session = sessions.removeValue(forKey: sessionID) else { return }
        await session.server.stop()
    }

    // Many agents exit without sending DELETE, so idle sessions would otherwise leak.
    private func startSweepingIfNeeded() {
        guard sweepTask == nil else { return }
        sweepTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(60))
                await self?.closeIdleSessions()
            }
        }
    }

    private func closeIdleSessions() async {
        let cutoff = Date.now.addingTimeInterval(-TimeInterval(idleTimeout.components.seconds))
        let idle = sessions.filter { $0.value.lastSeen < cutoff }.map(\.key)
        for sessionID in idle {
            await closeSession(sessionID)
        }
    }

    private static func isInitializeRequest(_ body: Data?) -> Bool {
        struct MethodProbe: Decodable { let method: String? }
        guard let body, let probe = try? JSONDecoder().decode(MethodProbe.self, from: body) else {
            return false
        }
        return probe.method == "initialize"
    }
}

private nonisolated struct FixedSessionIDGenerator: SessionIDGenerator {
    let sessionID: String
    func generateSessionID() -> String { sessionID }
}
