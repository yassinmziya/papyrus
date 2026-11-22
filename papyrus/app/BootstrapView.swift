//
//  BootstrapView.swift
//  papyrus
//
//  Created by Yassin Mziya on 11/20/26.
//

import SwiftData
import SwiftUI

struct BootstrapView: View {
    @Environment(\.openWindow) var openWindow
    @Query var notes: [Note]
    
    var body: some View {
        Color.red
            .task {
                notes.forEach { note in
                    openWindow(value: note.id)
                }
            }
            .onChange(of: notes.map(\.id)) { oldIDs, newIDs in
                for id in Set(newIDs).subtracting(oldIDs) {
                    openWindow(value: id)
                }
            }
    }
}

#Preview {
    BootstrapView()
}
