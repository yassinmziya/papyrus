//
//  papyrusApp.swift
//  papyrus
//
//  Created by Yassin Mziya on 10/31/26.
//

import SwiftData
import SwiftUI

@main
struct papyrusApp: App {
    @Environment(\.openWindow) var openWindow
    private let modelContainer: ModelContainer

    init() {
        let configuration = ModelConfiguration(cloudKitDatabase: .none)
        do {
            modelContainer = try ModelContainer(for: Note.self, configurations: configuration)
        } catch {
            // Falling back to an in-memory store would silently discard notes the user
            // believes are saved, so fail loudly until there is a recoverable startup UI.
            fatalError("Could not open the papyrus note store: \(error)")
        }

        let noteRepository = NoteRepository(modelContainer: modelContainer)
        Task {
            await MCPServerManager.shared.startServer(noteRepository: noteRepository)
        }
    }

    var body: some Scene {
        WindowGroup("Bootstrap", id: "bootstrap-view") {
            BootstrapView()
        }
        .modelContainer(modelContainer)
        .restorationBehavior(.disabled)
        .defaultSize(CGSize(width: .fourtyFiveX, height: .fourtyFiveX))
        
        WindowGroup(for: Note.ID.self) { $noteId in
            if let noteId {
                NoteView(noteID: noteId)
            }
        }
        .modelContainer(modelContainer)
        .commands {
            NoteCommands(modelContainer: modelContainer)
        }
        .restorationBehavior(.disabled) // BootstrapView handles restoration
        .defaultSize(CGSize(width: .fourtyFiveX, height: .fourtyFiveX))
    }
}

/* MARK: - NoteCommands */

struct NoteCommands: Commands {
    @Environment(\.openWindow) private var openWindow
    private let noteRepository: NoteRepository

    init(modelContainer: ModelContainer) {
        noteRepository = NoteRepository(modelContainer: modelContainer)
    }

    var body: some Commands {
        // Replaces the default File > New Window (⌘N) menu item
        CommandGroup(replacing: .newItem) {
            // BootstrapView opens the window when the new note appears in its query.
            Button("New Note") {
                do {
                    _ = try noteRepository.create()
                } catch {
                    print("Failed to create new note: \(error)")
                }
            }
            .keyboardShortcut("n", modifiers: .command)
        }
    }
}
