//
//  papyrusTests.swift
//  papyrusTests
//
//  Created by Yassin Mziya on 10/31/26.
//

import Foundation
import SwiftData
import Testing
@testable import papyrus

@MainActor
struct NoteTitleTests {

    @Test func emptyMarkdownHasNoTitle() {
        #expect(Note(markdown: "").title == nil)
    }

    @Test func whitespaceOnlyMarkdownHasNoTitle() {
        #expect(Note(markdown: "   \n\n\t  \n").title == nil)
    }

    @Test func titleComesFromFirstNonBlankLine() {
        let note = Note(markdown: "\n\n   \nGroceries\nmilk\n")
        #expect(note.title == "Groceries")
    }

    @Test func titleHandlesCarriageReturnLineEndings() {
        let note = Note(markdown: "\r\n# Standup\r\n- ship it\r\n")
        #expect(note.title == "Standup")
    }

    @Test func headingMarkerIsStripped() {
        #expect(Note(markdown: "# Shopping").title == "Shopping")
        #expect(Note(markdown: "###### Deep").title == "Deep")
    }

    @Test func inlineMarkdownSurvivesInTitle() {
        #expect(Note(markdown: "## **Today**").title == "**Today**")
    }

    @Test func hashWithoutSpaceIsNotAHeading() {
        #expect(Note(markdown: "#tag").title == "#tag")
    }

    @Test func moreThanSixHashesIsNotAHeading() {
        #expect(Note(markdown: "####### Seven").title == "####### Seven")
    }

    @Test func headingMarkerAloneYieldsNoTitle() {
        #expect(Note(markdown: "#\nreal content\n").title == nil)
        #expect(Note(markdown: "##   \nreal content\n").title == nil)
    }
}

@MainActor
struct NoteUpdateTests {

    @Test func creationTimestampsMatch() {
        let now = Date(timeIntervalSince1970: 1_000)
        let note = Note(markdown: "hi", now: now)
        #expect(note.createdAt == now)
        #expect(note.updatedAt == now)
    }

    @Test func editingRecomputesTitleAndTouchesUpdatedAt() {
        let created = Date(timeIntervalSince1970: 1_000)
        let edited = Date(timeIntervalSince1970: 2_000)
        let note = Note(markdown: "# First", now: created)
        let id = note.id

        note.updateMarkdown("# Second\nbody", at: edited)

        #expect(note.title == "Second")
        #expect(note.markdown == "# Second\nbody")
        #expect(note.updatedAt == edited)
        #expect(note.createdAt == created)
        #expect(note.id == id)
    }

    @Test func clearingContentClearsTitle() {
        let note = Note(markdown: "# Something", now: Date(timeIntervalSince1970: 1_000))
        note.updateMarkdown("", at: Date(timeIntervalSince1970: 2_000))
        #expect(note.title == nil)
    }

    @Test func reapplyingIdenticalContentLeavesTimestampAlone() {
        let created = Date(timeIntervalSince1970: 1_000)
        let note = Note(markdown: "# Same", now: created)

        note.updateMarkdown("# Same", at: Date(timeIntervalSince1970: 9_000))

        #expect(note.updatedAt == created)
    }
}

@MainActor
struct NotePersistenceTests {

    @Test func repositoryUpdatesNote() throws {
        try withTemporaryStore { url in
            let configuration = ModelConfiguration(url: url, cloudKitDatabase: .none)
            let container = try ModelContainer(for: Note.self, configurations: configuration)
            let repository = NoteRepository(modelContainer: container)
            let id = try repository.create(markdown: "# Before")

            try repository.updateNote(id: id, markdown: "# After\nbody")

            let descriptor = FetchDescriptor<Note>(predicate: #Predicate { $0.id == id })
            let note = try #require(container.mainContext.fetch(descriptor).first)
            #expect(note.id == id)
            #expect(note.title == "After")
            #expect(note.markdown == "# After\nbody")
        }
    }

    @Test func notesSurviveReopeningTheStore() throws {
        try withTemporaryStore { url in
            let markdown = "# Café ☕️\n\n```swift\nlet x = 1\n```\n\n   trailing spaces   \n"
            let created = Date(timeIntervalSince1970: 1_000)
            let id: UUID

            do {
                let context = try makeContext(at: url)
                let note = Note(markdown: markdown, now: created)
                id = note.id
                context.insert(note)
                try context.save()
            }

            let reopened = try makeContext(at: url)
            let notes = try reopened.fetch(FetchDescriptor<Note>())

            #expect(notes.count == 1)
            let restored = try #require(notes.first)
            #expect(restored.id == id)
            #expect(restored.markdown == markdown)
            #expect(restored.title == "Café ☕️")
            #expect(restored.createdAt == created)
            #expect(restored.updatedAt == created)
        }
    }

    @Test func editingOneNoteLeavesTheOtherAlone() throws {
        try withTemporaryStore { url in
            let keepId: UUID

            do {
                let context = try makeContext(at: url)
                let edited = Note(markdown: "# Edit me")
                let keep = Note(markdown: "# Leave me")
                keepId = keep.id
                context.insert(edited)
                context.insert(keep)
                try context.save()

                edited.updateMarkdown("# Edited")
                try context.save()
            }

            let reopened = try makeContext(at: url)
            let notes = try reopened.fetch(FetchDescriptor<Note>())

            #expect(notes.count == 2)
            let keep = try #require(notes.first { $0.id == keepId })
            #expect(keep.title == "Leave me")
            #expect(notes.contains { $0.title == "Edited" })
        }
    }

    @Test func deletingANoteRemovesOnlyThatNote() throws {
        try withTemporaryStore { url in
            let survivorId: UUID

            do {
                let context = try makeContext(at: url)
                let doomed = Note(markdown: "# Doomed")
                let survivor = Note(markdown: "# Survivor")
                survivorId = survivor.id
                context.insert(doomed)
                context.insert(survivor)
                try context.save()

                context.delete(doomed)
                try context.save()
            }

            let reopened = try makeContext(at: url)
            let notes = try reopened.fetch(FetchDescriptor<Note>())

            #expect(notes.count == 1)
            #expect(notes.first?.id == survivorId)
        }
    }

    private func makeContext(at url: URL) throws -> ModelContext {
        let configuration = ModelConfiguration(url: url, cloudKitDatabase: .none)
        let container = try ModelContainer(for: Note.self, configurations: configuration)
        let context = ModelContext(container)
        context.autosaveEnabled = false
        return context
    }

    private func withTemporaryStore(_ body: (URL) throws -> Void) throws {
        let directory = URL.temporaryDirectory.appending(path: "papyrus-tests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        try body(directory.appending(path: "notes.store"))
    }
}
