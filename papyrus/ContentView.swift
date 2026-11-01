//
//  ContentView.swift
//  papyrus
//
//  Created by Yassin Mziya on 10/31/26.
//

import MarkdownEngine
import MarkdownEngineCodeBlocks
import SwiftUI

struct ContentView: View {
    
    @State var text = "Hello, world!"
    
    let configuration = {
        var configuration = MarkdownEditorConfiguration.default
        configuration.services = MarkdownEditorServices(
            syntaxHighlighter: HighlightJSBridge()
        )
        configuration.extensions = [HighlightExtension(), StrikethroughExtension(), ContainerExtension()]
        return configuration
    }()
    
    var body: some View {
        NativeTextViewWrapper(text: $text, configuration: configuration, fontSize: 12)
            .padding(.halfX)
    }
}

#Preview {
    ContentView()
}
