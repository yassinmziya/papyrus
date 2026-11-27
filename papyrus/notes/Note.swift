//
//  Note.swift
//  papyrus
//

import Foundation
import SwiftData

@Model
final class Note {

    private(set) var id: UUID = UUID()
    private(set) var title: String?
    private(set) var markdown: String = ""
    private(set) var createdAt: Date = Date()
    private(set) var updatedAt: Date = Date()
    var frameDescriptor: String?
    var fontSize: Double = 12

    init(markdown: String = "", now: Date = .now) {
        self.id = UUID()
        self.markdown = markdown
        self.title = Self.derivedTitle(from: markdown)
        self.createdAt = now
        self.updatedAt = now
    }

    func updateMarkdown(_ markdown: String, at date: Date = .now) {
        guard markdown != self.markdown else { return }
        self.markdown = markdown
        self.title = Self.derivedTitle(from: markdown)
        self.updatedAt = date
    }

    private static func derivedTitle(from markdown: String) -> String? {
        var title: String?
        markdown.enumerateLines { line, stop in
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { return }
            title = stripHeadingMarker(from: trimmed)
            stop = true
        }
        return title
    }

    private static func stripHeadingMarker(from line: String) -> String? {
        let hashes = line.prefix(while: { $0 == "#" })
        guard (1...6).contains(hashes.count) else {
            return line.isEmpty ? nil : line
        }

        let remainder = line.dropFirst(hashes.count)
        guard let next = remainder.first else { return nil }
        guard next.isWhitespace else { return line }

        let stripped = remainder.trimmingCharacters(in: .whitespaces)
        return stripped.isEmpty ? nil : stripped
    }
}
