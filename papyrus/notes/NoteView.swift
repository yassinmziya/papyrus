//
//  NoteView.swift
//  papyrus
//
//  Created by Yassin Mziya on 10/31/26.
//

import MarkdownEngine
import MarkdownEngineCodeBlocks
import SwiftData
import SwiftUI

struct NoteView: View {
    @Query private var notes: [Note]
    private let repository: NoteRepository
    
    init(noteID: Note.ID, repository: NoteRepository) {
        self.repository = repository
        var descriptor = FetchDescriptor<Note>(
            predicate: #Predicate { $0.id == noteID }
        )
        descriptor.fetchLimit = 1
        _notes = Query(descriptor)
    }
    
    var body: some View {
        Group {
            if let note = notes.first {
                NoteContentView(note: note, repository: repository)
            }
        }
        .onDisappear {
            if let note = notes.first {
                repository.deleteNote(note)
            }
        }
    }
}

private struct NoteContentView: View {
    @Bindable var note: Note
    let repository: NoteRepository
    
    let configuration = {
        var configuration = MarkdownEditorConfiguration.default
        configuration.services = MarkdownEditorServices(
            syntaxHighlighter: HighlightJSBridge()
        )
        configuration.extensions = [HighlightExtension(), StrikethroughExtension(), ContainerExtension()]
        return configuration
    }()
    
    var body: some View {
        let fontSize = $note.fontSize
        NativeTextViewWrapper(
            text: Binding(
                get: {
                    note.markdown
                },
                set: {
                    repository.updateNote(note, markdown: $0)
                }),
            configuration: configuration,
            fontSize: CGFloat(fontSize.wrappedValue)
        )
        .padding(.horizontal, .halfX)
        .background {
            HStack {
                Button("Increase Font Size") {
                    fontSize.wrappedValue += 1
                }
                .keyboardShortcut("+", modifiers: .command)
                Button("Decrease Font Size") {
                    fontSize.wrappedValue = max(1, fontSize.wrappedValue - 1)
                }
                .keyboardShortcut("-", modifiers: .command)
            }
            .frame(width: 0, height: 0)
            .opacity(0)
        }
        .background {
            WindowFrameSaver(initialFrame: note.frameDescriptor) { frameDescriptor in
                repository.updateFrame(note, frameDescriptor: frameDescriptor)
            }
        }
    }
}

#Preview {
    let configuration = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let container = try! ModelContainer(for: Note.self, configurations: configuration)
    let repository = NoteRepository(modelContainer: container)
    let note = Note()
    container.mainContext.insert(note)
    return NoteView(noteID: note.id, repository: repository)
        .modelContainer(container)
}
