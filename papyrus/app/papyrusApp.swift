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
        Window("Bootstrap", id: "bootstrap-view") {
            BootstrapView()
        }
        .modelContainer(modelContainer)
        
        WindowGroup(for: Note.ID.self) { $noteId in
            if let noteId {
                NoteView(noteID: noteId)
            }
        }
        .modelContainer(modelContainer)
        .commands {
            NoteCommands(modelContainer: modelContainer)
        }
        .restorationBehavior(.disabled)
    }
}

struct NoteCommands: Commands {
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
