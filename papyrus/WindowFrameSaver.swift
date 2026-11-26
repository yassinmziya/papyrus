//
//  WindowFrameSaver.swift
//  papyrus
//
//  Created by Yassin Mziya on 11/26/26.
//


import SwiftUI
import Foundation

struct WindowFrameSaver: NSViewRepresentable {
    let initialFrame: String?
    let onFrameChange: (String) -> Void
    
    // MARK: - NSViewRepresentable
    
    func makeNSView(context: Context) -> WindowObserverView {
        let view = WindowObserverView()
        view.initialFrame = initialFrame
        view.onFrameChange = onFrameChange
        return view
    }
    
    func updateNSView(_ view: WindowObserverView, context: Context) {
        view.onFrameChange = onFrameChange         // keep the closure fresh
    }
}
