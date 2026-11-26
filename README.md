# papyrus

An MCP-powered Stickies app for the Mac. It runs a local MCP server inside the app, so an
AI agent can create and edit your notes while you work in the same window.

## Getting started

You need a Mac running macOS 26.6 or later. Use Xcode 27.1; Xcode 26 cannot open
the current project file format.

1. Clone the repo and open the project:

   ```sh
   git clone <repo-url>
   cd papyrus
   open papyrus.xcodeproj
   ```

2. Let Xcode fetch dependencies. This project uses Swift Package Manager, which is built
   into Xcode. There is no `pod install` or `npm install` step. The first time you open the
   project, Xcode reads `Package.resolved` and downloads every package at the exact version
   pinned there. Watch the status bar at the top of the window for "Resolving Package
   Graph" and wait for it to finish.

3. Press ⌘R to build and run.

If package resolution gets stuck or fails, use **File > Packages > Reset Package Caches**,
then **File > Packages > Resolve Package Versions**.

## Checking the MCP server

The MCP server starts at launch and listens on `127.0.0.1:7777`. Only one running copy of the app can hold that port.

```sh
curl http://127.0.0.1:7777/health
```

Point agents at `http://127.0.0.1:7777/mcp` with the HTTP (streamable) transport. Each agent gets its own session, keyed by the `Mcp-Session-Id` header. The `new_note` tool creates a note and opens its window.

| Tool | Behavior |
| --- | --- |
| `new_note` | Creates and saves a note, then requests its window. Accepts optional title and body fields. |
| `list_notes` | Returns note IDs, titles, and update times. |
| `get_note` | Returns a note's full markdown and metadata by ID. |
| `update_note` | Replaces a note's full markdown, saves it, and returns the updated details. |

## Notes and windows

At launch, Papyrus fetches saved note IDs and queues their windows for opening.
If the store is empty, it creates and saves a welcome note instead.
`NoteWindowCoordinator` handles these requests and new notes from both Command-N
and MCP. The SwiftUI scene observes the queue and calls `openWindow`.

The app no longer presents a bootstrap window. Automatic launch presentation and
SwiftUI restoration are disabled because the coordinator handles opening notes.

SwiftUI reads notes through ID-filtered `@Query` instances. The editor binds directly
to the note's markdown, so MCP updates do not depend on a separate editor text copy.
`NoteRepository` centralizes creation, editing, deletion, and window-position writes.
UI mutations use SwiftData autosave; note creation and MCP updates save explicitly.

`MCPNoteReader` provides summary and detail snapshots for MCP responses. It and the
repository share the same container's main context. Startup uses the repository's
ID query rather than MCP response models.

Currently, `NoteView.onDisappear` deletes its note. Closing a note window is not a
hide action, and disappearance is not limited to an explicit window close.

## Project layout

| Path | What it is |
| --- | --- |
| `papyrus/app/papyrusApp.swift` | App entry point. Owns the SwiftData container, starts the MCP server, declares one window per note, and adds File > New Note (⌘N). |
| `papyrus/notes/NoteWindowCoordinator.swift` | Queues window requests and prepares saved or welcome notes at startup. |
| `papyrus/notes/Note.swift` | The `Note` SwiftData model. Stores raw markdown plus metadata. |
| `papyrus/notes/NoteRepository.swift` | Shared main-actor note mutations and startup ID fetching. |
| `papyrus/notes/NoteView.swift` | Reactive note query, model-backed editor binding, and repository-routed UI writes. |
| `papyrus/windows/` | Window-frame restoration and move/resize observation. |
| `papyrus/mcp/MCPNoteReader.swift` | MCP-specific read queries and summary/detail response models. |
| `papyrus/mcp/MCPServerManager.swift` | HTTP routes, MCP server setup, and tool handlers. |
| `papyrus/mcp/MCPSessionRouter.swift` | Gives each agent its own MCP server and transport, keyed by session ID. |
| `papyrus/mcp/tools/` | MCP tool definitions and handlers. |
| `papyrus/utils/` | Small shared extensions. |
| `papyrusTests/` | Unit tests. Run with ⌘U. |
| `papyrusUITests/` | UI tests. |

## Dependencies

All pulled in via Swift Package Manager:

- [modelcontextprotocol/swift-sdk](https://github.com/modelcontextprotocol/swift-sdk) — MCP server
- [swhitty/FlyingFox](https://github.com/swhitty/FlyingFox) — the local HTTP server
- [nodes-app/swift-markdown-engine](https://github.com/nodes-app/swift-markdown-engine) — markdown rendering

To add another package, use **File > Add Package Dependencies** in Xcode and paste the
repo URL. Commit the updated `Package.resolved` so everyone builds against the same
versions.
