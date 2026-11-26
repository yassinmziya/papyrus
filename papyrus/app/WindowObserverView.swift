//
//  WindowObserverView.swift
//  papyrus
//
//  Created by Yassin Mziya on 11/26/26.
//

import AppKit
import Foundation

final class WindowObserverView: NSView {
    var initialFrame: String?
    var onFrameChange: ((String) -> Void)?
    private var observers: [NSObjectProtocol] = []

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        stopObserving()
        guard let window else { return }          // nil when removed from a window

        if let initialFrame {
            window.setFrame(from: initialFrame)   // RESTORE
        }
        startObserving(window)                    // then SAVE going forward
    }

    private func startObserving(_ window: NSWindow) {
        let notificationNames = [NSWindow.didMoveNotification, NSWindow.didResizeNotification]
        observers = notificationNames.map { notification in
            NotificationCenter.default.addObserver(forName: notification, object: window, queue: .main) { [weak self, weak window] _ in
                guard let strongSelf = self, let window else { return }
                strongSelf.onFrameChange?(window.frameDescriptor)
            }
        }
    }

    private func stopObserving() {
        observers.forEach(NotificationCenter.default.removeObserver)
        observers = []
    }
    
    deinit {
        stopObserving()
    }
}
