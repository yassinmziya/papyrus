# papyrus

An MCP-powered Stickies app for the Mac. It runs a local MCP server inside the app, so an
AI agent can create and edit your notes while you work in the same window.

## Getting started

You need a Mac running macOS 26.6 or later and Xcode 26 (from the App Store).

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

## Project layout

| Path | What it is |
| --- | --- |
| `papyrus/app/papyrusApp.swift` | App entry point. Owns the SwiftData container, starts the MCP server, declares one window per note, and adds File > New Note (⌘N). |
| `papyrus/app/BootstrapView.swift` | Launch window that reopens a window for every saved note and opens one for each new note. |
| `papyrus/Note.swift` | The `Note` SwiftData model. Stores raw markdown plus metadata. |
| `papyrus/NoteRepository.swift` | Main-actor access to notes, shared by the menu and MCP tools. |
| `papyrus/NoteView.swift` | The editor for a single note. |
| `papyrus/mcp/MCPServerManager.swift` | HTTP routes, MCP server setup, and tool handlers. |
| `papyrus/mcp/MCPSessionRouter.swift` | Gives each agent its own MCP server and transport, keyed by session ID. |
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
