//
//  papyrusApp.swift
//  papyrus
//
//  Created by Yassin Mziya on 10/31/26.
//

import SwiftUI

@main
struct papyrusApp: App {
    
    private let mcpServerManager = MCPServerManager()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .task {
                    await mcpServerManager.startServer()
                }
        }
    }
}
