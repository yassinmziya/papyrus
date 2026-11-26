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
    @State private var noteWindowCoordinator: NoteWindowCoordinator
    private let modelContainer: ModelContainer
    private let noteRepository: NoteRepository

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
        self.noteRepository = noteRepository
        let noteReader = MCPNoteReader(modelContainer: modelContainer)
        let coordinator = NoteWindowCoordinator(repository: noteRepository)
        _noteWindowCoordinator = State(initialValue: coordinator)

        do {
            try coordinator.prepareInitialWindows()
        } catch {
            print("[papyrusApp] Failed to prepare initial note windows: \(error)")
        }

        Task {
            await MCPServerManager.shared.startServer(
                noteRepository: noteRepository,
                noteReader: noteReader,
                noteWindowCoordinator: coordinator
            )
        }
    }

    var body: some Scene {
        WindowGroup(for: Note.ID.self) { $noteId in
            if let noteId {
                NoteView(noteID: noteId, repository: noteRepository)
            }
        }
        .modelContainer(modelContainer)
        .commands {
            NoteCommands(noteWindowCoordinator: noteWindowCoordinator)
        }
        .onChange(of: noteWindowCoordinator.pendingWindowIDs, initial: true) {
            for id in noteWindowCoordinator.takeWindowRequests() {
                openWindow(value: id)
            }
        }
        .restorationBehavior(.disabled)
        .defaultSize(CGSize(width: .fourtyFiveX, height: .fourtyFiveX))
        .defaultLaunchBehavior(.suppressed)
    }
}

/* MARK: - NoteCommands */

struct NoteCommands: Commands {
    let noteWindowCoordinator: NoteWindowCoordinator

    var body: some Commands {
        // Replaces the default File > New Window (⌘N) menu item
        CommandGroup(replacing: .newItem) {
            Button("New Note") {
                do {
                    _ = try noteWindowCoordinator.createAndShowNote()
                } catch {
                    print("Failed to create new note: \(error)")
                }
            }
            .keyboardShortcut("n", modifiers: .command)
        }
    }
}
