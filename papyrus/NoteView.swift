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
    @Environment(\.modelContext) private var modelContext
    @Query private var notes: [Note]
    
    init(noteID: Note.ID) {
        var descriptor = FetchDescriptor<Note>(
            predicate: #Predicate { $0.id == noteID }
        )
        descriptor.fetchLimit = 1
        _notes = Query(descriptor)
    }
    
    var body: some View {
        Group {
            if let note = notes.first {
                NoteContentView(note: note)
            }
        }
        .onDisappear {
            if let note = notes.first {
                modelContext.delete(note)
            }
        }
    }
}

private struct NoteContentView: View {
    @Environment(\.modelContext) private var modelContext
    let note: Note
    @State var text = ""
    
    let configuration = {
        var configuration = MarkdownEditorConfiguration.default
        configuration.services = MarkdownEditorServices(
            syntaxHighlighter: HighlightJSBridge()
        )
        configuration.extensions = [HighlightExtension(), StrikethroughExtension(), ContainerExtension()]
        return configuration
    }()
    
    var body: some View {
        NativeTextViewWrapper(
            text: $text,
            configuration: configuration,
            fontSize: 12
        )
        .padding(.halfX)
        .onAppear {
            text = note.markdown
        }
        .onChange(of: text) { oldValue, newValue in
            note.updateMarkdown(newValue)
        }
        .background {
            WindowFrameSaver(initialFrame: note.frameDescriptor) { frameDescriptor in
                note.frameDescriptor = frameDescriptor
            }
        }
    }
}

#Preview {
    let note = Note()
    NoteView(noteID: note.id)
        .modelContainer(for: Note.self, inMemory: true) { result in
            if case .success(let container) = result {
                container.mainContext.insert(note)
            }
        }
}
