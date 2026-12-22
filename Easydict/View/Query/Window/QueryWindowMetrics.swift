//
//  QueryWindowMetrics.swift
//  Easydict
//
//  Copyright © 2026 izual. All rights reserved.
//

import AppKit
import Defaults

/// Size constraints and persisted frames for the translation panel.
@MainActor
final class QueryWindowMetrics {
    // MARK: Lifecycle

    private init() {
        guard let screen else { return }
        let config = MyConfiguration.shared
        if config.windowFrameWithType(.fixed) == .zero {
            let scale = 1727 / max(1, screen.frame.width)
            let frame = NSRect(
                x: screen.visibleFrame.width / 2, y: screen.visibleFrame.height / 2,
                width: 420 * scale, height: minimum.height
            )
            config.setWindowFrame(frame, windowType: .fixed)
        }
    }

    // MARK: Internal

    static let shared = QueryWindowMetrics()

    let minimum = CGSize(width: 360, height: 40)
    private(set) var screen: NSScreen? = NSScreen.main

    func updateScreen(_ screen: NSScreen?) {
        self.screen = screen ?? NSScreen.main
    }

    func maximum(on display: NSScreen?) -> CGSize {
        guard let display = display ?? screen ?? NSScreen.main else { return minimum }
        let size = display.visibleFrame.size
        let fraction = CGFloat(MyConfiguration.shared.maxWindowHeightPercentage) / 100
        return CGSize(width: size.width, height: min(size.height, max(minimum.height, size.height * fraction)))
    }

    func inputViewMinHeight(_ type: QueryWindowType) -> CGFloat {
        guard MyConfiguration.shared.showInputTextField(key: .inputFieldCellVisible, windowType: type) else { return 0 }
        return 65
    }

    func inputViewMaxHeight(_ type: QueryWindowType) -> CGFloat {
        guard MyConfiguration.shared.showInputTextField(key: .inputFieldCellVisible, windowType: type) else { return 0 }
        if type == .fixed, let main = NSScreen.main {
            let limit = Defaults[.inputHeightLimit]
            return min(main.frame.height * 0.3, limit > 0 ? CGFloat(limit) : .infinity)
        }
        return 75
    }

    func frame(for type: QueryWindowType) -> CGRect {
        MyConfiguration.shared.windowFrameWithType(type)
    }

    func save(_ window: QueryWindow) {
        let config = MyConfiguration.shared
        let type = window.windowType
        let frame = window.frame
        config.setWindowFrame(frame, windowType: type)
        guard config.fixedWindowPosition == .former else { return }
        QueryWindowManager.shared.placement.lastPoint = NSPoint(x: frame.midX, y: frame.midY)
        guard let visible = screen?.visibleFrame else { return }
        config.formerFixedScreenVisibleFrame = visible
    }
}
