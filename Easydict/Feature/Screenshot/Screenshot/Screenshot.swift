//
//  Screenshot.swift
//  Easydict
//
//  Created by tisfeng on 2025/3/12.
//  Copyright © 2025 izual. All rights reserved.
//

import AppKit
import Foundation
import SwiftUI

// MARK: - Screenshot

class Screenshot {
    // MARK: Public

    public static let shared = Screenshot()

    public private(set) var isTakingScreenshot = false

    public func startCapture(completion: @escaping (NSImage?, NSScreen?, CGPoint) -> ()) {
        if isTakingScreenshot {
            completion(nil, nil, .zero)
            return
        }

        let hasScreenCapturePermission = CGPreflightScreenCaptureAccess()
        if !hasScreenCapturePermission {
            if !hasRequestedPermission {
                hasRequestedPermission = true
                /**
                 This method will prompt to get screen capture access if not already granted only once.

                 If you trigger the prompt and the user `denies` it, you cannot bring up the prompt again - the user must manually enable it in System Preferences.
                 */
                CGRequestScreenCaptureAccess()
            } else {
                showScreenCapturePermissionAlert()
            }
            completion(nil, nil, .zero)
            return
        }

        isTakingScreenshot = true
        captureSessionID = UUID()
        pushCrosshairCursor()
        setupEventMonitor()
        showOverlayWindow(completion: completion)
    }

    // MARK: Internal

    var overlayWindows: [NSScreen: NSWindow] = [:]
    var overlayViewStates: [NSScreen: ScreenshotState] = [:]

    var eventMonitor: Any?
    let keyboardEventTap = ScreenshotKeyboardEventTap()
    var isKeyboardAvailable = true
    private(set) var captureSessionID: UUID?

    /// Work item for the delayed screenshot capture after pressing 'D' for preview.
    var previewScreenshotWorkItem: DispatchWorkItem?

    func finishCapture(_ image: NSImage?) {
        finishCapture(image, screen: nil, anchor: .zero)
    }

    /// Cancels the scheduled preview screenshot task, if any.
    func cancelPreviewScreenshotTimer() {
        previewScreenshotWorkItem?.cancel()
        previewScreenshotWorkItem = nil
    }

    /// Crops the selected region from the active overlay.
    /// - Parameters:
    ///   - screen: The screen to capture from.
    ///   - rect: The rectangle area to capture within the screen coordinates.
    ///   - dragEnd: The screen-local endpoint, or nil when reusing the previous rectangle.
    func performScreenshot(screen: NSScreen, rect: CGRect, dragEnd: CGPoint? = nil) {
        guard let snapshot = snapshots[screen], captureSessionID != nil else { return }
        NSLog("Performing screenshot, screen frame: \(screen.frame), rect: \(rect)")

        // Convert the selection endpoint from overlay coordinates to AppKit screen coordinates.
        let localAnchor = dragEnd ?? CGPoint(x: rect.maxX, y: rect.maxY)
        let anchor = CGPoint(x: screen.frame.minX + localAnchor.x, y: screen.frame.maxY - localAnchor.y)

        // Reset the state for the specific screen to hide selection UI etc.
        overlayViewStates[screen]?.reset()

        // Save last screenshot rect and screen
        lastScreenshotRect = rect
        lastScreen = screen

        // Crop the exact pixels shown in the overlay, even if the underlying app has changed.
        let image = snapshot.copySelection(rect, screenSize: screen.frame.size)
            .map { NSImage(cgImage: $0, size: .zero) }
        finishCapture(image, screen: screen, anchor: anchor)
    }

    // MARK: Private

    /// Serial queue for off-main diagnostic PNG encoding, disk writes, and pruning.
    private static let diagnosticSaveQueue = DispatchQueue(
        label: "com.izual.Easydict.diagnostic-screenshot-save",
        qos: .utility
    )

    /// The completion handler passed from startCapture.
    private var captureCompletionHandler: ((NSImage?, NSScreen?, CGPoint) -> ())?

    private var snapshots: [NSScreen: CGImage] = [:]

    /// Tracks whether the crosshair cursor is currently pushed onto the cursor stack.
    private var hasPushedCrosshairCursor = false

    private func finishCapture(_ image: NSImage?, screen: NSScreen?, anchor: CGPoint) {
        guard isTakingScreenshot else { return }
        cancelPreviewScreenshotTimer()
        captureSessionID = nil
        isTakingScreenshot = false
        popCrosshairCursor()

        let completion = captureCompletionHandler
        captureCompletionHandler = nil
        hideAllOverlayWindows()
        removeEventMonitor()
        overlayViewStates.removeAll()

        // Result windows may activate the app; no old capture cleanup runs after them.
        completion?(image, screen, anchor)

        if let cgImage = image?.toCGImage(), let imageSize = image?.size {
            let directory = AppPathManager.current.ocrImageDirectory
            Self.diagnosticSaveQueue.async {
                let copy = NSImage(cgImage: cgImage, size: imageSize)
                Self.saveDiagnosticScreenshot(copy, in: directory)
            }
        }
    }

    /// Applies the crosshair cursor immediately.
    private func updateCrosshairCursor() {
        NSCursor.crosshair.set()
    }

    private func pushCrosshairCursor() {
        guard !hasPushedCrosshairCursor else { return }
        NSCursor.crosshair.push()
        updateCrosshairCursor()
        hasPushedCrosshairCursor = true
    }

    /// Pops the crosshair cursor from the cursor stack after capture finishes.
    private func popCrosshairCursor() {
        guard hasPushedCrosshairCursor else { return }
        NSCursor.pop()
        hasPushedCrosshairCursor = false
    }

    private func showOverlayWindow(completion: @escaping (NSImage?, NSScreen?, CGPoint) -> ()) {
        // Store the completion handler
        captureCompletionHandler = completion

        overlayViewStates.removeAll()
        hideAllOverlayWindows()

        guard let sessionID = captureSessionID else { return }
        Task { @MainActor in
            for screen in NSScreen.screens {
                guard captureSessionID == sessionID else { return }
                do {
                    let image = try await screen.captureDisplay()
                    guard captureSessionID == sessionID else { return }
                    snapshots[screen] = image
                    createOverlayWindow(for: screen, image: image)
                } catch {
                    logError("Display capture failed: \(error)")
                }
            }
            if captureSessionID == sessionID, overlayWindows.isEmpty { finishCapture(nil) }
        }
    }

    private func createOverlayWindow(for screen: NSScreen, image: CGImage) {
        let window = ScreenshotOverlayWindow(
            contentRect: screen.frame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        window.level = .screenSaver
        window.acceptsMouseMovedEvents = true
        window.backgroundColor = .clear
        window.isOpaque = false
        // Keep the full-screen snapshot stationary when the panel appears or disappears.
        window.animationBehavior = .none
        window.hidesOnDeactivate = false
        window.becomesKeyOnlyIfNeeded = true
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        let state = ScreenshotState(screen: screen)
        state.isKeyboardAvailable = isKeyboardAvailable
        let contentView = ScreenshotOverlayView(state: state, image: image)
        let hostingView = ScreenshotOverlayHostingView(rootView: contentView)
        hostingView.onMouseMoved = { [weak state] in state?.handleMouseMoved() }
        window.contentView = hostingView
        if let contentView = window.contentView {
            window.invalidateCursorRects(for: contentView)
        }

        overlayWindows[screen] = window
        overlayViewStates[screen] = state
        window.orderFrontRegardless()
    }

    private func hideAllOverlayWindows() {
        for (_, window) in overlayWindows {
            window.orderOut(nil)
        }
        overlayWindows.removeAll()
        snapshots.removeAll()
    }
}

extension Screenshot {
    /// Saves a screenshot before pruning the oldest diagnostic captures.
    static func saveDiagnosticScreenshot(_ image: NSImage, in directory: URL) {
        let prefix = "snip_image"
        let timestamp = String.fileTimestampFormatter(includingMilliseconds: true).string(from: .now)
        let filename = "\(prefix)_\(timestamp)"
        let fileManager = FileManager.default
        var file = directory.appendingPathComponent("\(filename).png")
        if fileManager.fileExists(atPath: file.path) {
            file = directory.appendingPathComponent("\(filename)_\(UUID().uuidString).png")
        }
        guard image.write(to: file, using: .png) else { return }

        do {
            let keys: Set<URLResourceKey> = [.isRegularFileKey, .contentModificationDateKey]
            let files = try fileManager.contentsOfDirectory(
                at: directory, includingPropertiesForKeys: Array(keys), options: .skipsHiddenFiles
            )
            let screenshots = try files.compactMap { url -> (url: URL, modifiedAt: Date)? in
                let name = url.lastPathComponent
                // Count the single image left by older versions in the same retention limit.
                guard name == "\(prefix).png" || (name.hasPrefix("\(prefix)_") && url.pathExtension == "png") else {
                    return nil
                }
                let values = try url.resourceValues(forKeys: keys)
                guard values.isRegularFile == true else { return nil }
                return (url, values.contentModificationDate ?? .distantPast)
            }.sorted {
                ($0.modifiedAt, $0.url.lastPathComponent) > ($1.modifiedAt, $1.url.lastPathComponent)
            }

            for screenshot in screenshots.dropFirst(10) {
                try fileManager.removeItem(at: screenshot.url)
            }
        } catch {
            logError("Failed to prune diagnostic screenshots: \(error)")
        }
    }
}

// MARK: - ScreenshotOverlayWindow

/// Receives screenshot mouse input while preserving the frontmost application.
final class ScreenshotOverlayWindow: NSPanel {
    override var canBecomeKey: Bool {
        false
    }

    override var canBecomeMain: Bool {
        false
    }
}

// MARK: - CGImage

extension CGImage {
    /// A cropped subimage shares the full display buffer. Keep only the selected pixels alive for OCR.
    fileprivate func copySelection(_ rect: CGRect, screenSize: CGSize) -> CGImage? {
        let transform = CGAffineTransform(
            scaleX: CGFloat(width) / screenSize.width,
            y: CGFloat(height) / screenSize.height
        )
        guard let crop = cropping(to: rect.applying(transform).integral),
              let context = CGContext(
                  data: nil, width: crop.width, height: crop.height, bitsPerComponent: 8, bytesPerRow: 0,
                  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              ) else { return nil }
        context.draw(crop, in: CGRect(x: 0, y: 0, width: crop.width, height: crop.height))
        return context.makeImage()
    }
}
