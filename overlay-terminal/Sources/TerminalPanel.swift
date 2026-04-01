import AppKit
import SwiftTerm

class TerminalPanel: NSPanel {
    
    private var terminalViewController: TerminalViewController?
    private var dragRegion: NSView?
    
    // Fenster-Dimensionen (Command Palette Style)
    private let panelWidth: CGFloat = 700
    private let panelHeight: CGFloat = 300
    private let dragRegionHeight: CGFloat = 30
    
    // UserDefaults Key für abgerundete Ecken
    private let roundedCornersKey = "TerminalPanel.roundedCorners"
    
    // Aktueller Eckenradius
    private var cornerRadius: CGFloat {
        return UserDefaults.standard.bool(forKey: roundedCornersKey) ? 12.0 : 0.0
    }
    
    init() {
        // Berechne initiale Frame-Position (Command Palette Style - oben zentriert, über Notch)
        let screenFrame = NSScreen.main?.frame ?? .zero
        let visibleFrame = NSScreen.main?.visibleFrame ?? .zero
        
        // Horizontal zentriert auf dem gesamten Bildschirm
        let xPos = (screenFrame.width - panelWidth) / 2 + screenFrame.origin.x
        // Oben am Bildschirmrand (über die Notch hinweg) - daher fullScreen height
        let yPos = screenFrame.height + screenFrame.origin.y
        
        let initialFrame = NSRect(x: xPos, y: yPos, width: panelWidth, height: panelHeight)
        
        super.init(
            contentRect: initialFrame,
            styleMask: [.borderless, .nonactivatingPanel, .hudWindow],
            backing: .buffered,
            defer: false
        )
        
        configurePanel()
        setupContent()
        setupDragRegion()
        applyCornerRadius()
    }
    
    private func configurePanel() {
        // Floating Level - über normalen Fenstern, aber unter der Menu Bar
        self.level = .floating
        
        // collectionBehavior für Command Palette Style:
        // - fullScreenAuxiliary: Kann in Fullscreen Spaces erscheinen
        // - stationery: Terminal bleibt stationary (zieht nicht mit Space-Wechsel mit)
        self.collectionBehavior = [.fullScreenAuxiliary, .stationary]
        
        // Transparenter Hintergrund (70% opaque = 30% transparent - angenehmerer Effekt)
        self.isOpaque = false
        self.backgroundColor = NSColor.black.withAlphaComponent(0.70)
        
        // Schatten aktivieren
        self.hasShadow = true
        
        // Keine Titelzeile
        self.titlebarAppearsTransparent = true
        self.titleVisibility = .hidden
        
        // Rahmenslos
        self.styleMask = [.borderless]
        
        // Focus-Verhalten optimieren
        self.becomesKeyOnlyIfNeeded = false
        self.hidesOnDeactivate = false
        
        // Initial versteckt
        self.orderOut(nil)
    }
    
    private func setupContent() {
        // Terminal View Controller erstellen und einbetten
        terminalViewController = TerminalViewController()
        self.contentViewController = terminalViewController
    }
    
    private func setupDragRegion() {
        guard let contentView = self.contentView else { return }
        
        // Drag-Region oben im Panel
        dragRegion = NSView(frame: NSRect(x: 0, y: panelHeight - dragRegionHeight, width: panelWidth, height: dragRegionHeight))
        dragRegion?.wantsLayer = true
        dragRegion?.layer?.backgroundColor = NSColor.clear.cgColor
        
        // Cursor für Drag
        dragRegion?.addTrackingArea(NSTrackingArea(
            rect: dragRegion?.bounds ?? .zero,
            options: [.activeAlways, .mouseMoved, .mouseEnteredAndExited],
            owner: self,
            userInfo: nil
        ))
        
        contentView.addSubview(dragRegion!)
        
        // Close-Button hinzufügen (optional)
        setupCloseButton()
    }
    
    private func setupCloseButton() {
        guard let contentView = self.contentView else { return }
        
        let buttonWidth: CGFloat = 24
        let buttonHeight: CGFloat = 24
        let rightMargin: CGFloat = 8
        let verticalSpacing: CGFloat = 4
        let topMargin: CGFloat = 8
        
        // Close-Button (×) oben rechts
        let closeButton = NSButton(frame: NSRect(
            x: panelWidth - buttonWidth - rightMargin,
            y: panelHeight - buttonHeight - topMargin,
            width: buttonWidth,
            height: buttonHeight
        ))
        closeButton.title = "×"
        closeButton.bezelStyle = .regularSquare
        closeButton.isBordered = false
        closeButton.font = NSFont.systemFont(ofSize: 16, weight: .medium)
        closeButton.target = self
        closeButton.action = #selector(closeButtonClicked)
        closeButton.contentTintColor = NSColor.white.withAlphaComponent(0.7)
        
        contentView.addSubview(closeButton)
        
        // Copy-Button (⧉) unter dem Close-Button
        let copyButton = NSButton(frame: NSRect(
            x: panelWidth - buttonWidth - rightMargin,
            y: panelHeight - buttonHeight - topMargin - buttonHeight - verticalSpacing,
            width: buttonWidth,
            height: buttonHeight
        ))
        copyButton.title = "⧉"
        copyButton.bezelStyle = .regularSquare
        copyButton.isBordered = false
        copyButton.font = NSFont.systemFont(ofSize: 14, weight: .medium)
        copyButton.target = self
        copyButton.action = #selector(copyButtonClicked)
        copyButton.toolTip = "Terminal-Output kopieren"
        copyButton.contentTintColor = NSColor.white.withAlphaComponent(0.7)
        
        contentView.addSubview(copyButton)
        
        // Copy All-Button (⧉⧉) unter dem Copy-Button
        let copyAllButton = NSButton(frame: NSRect(
            x: panelWidth - buttonWidth - rightMargin,
            y: panelHeight - buttonHeight - topMargin - (buttonHeight + verticalSpacing) * 2,
            width: buttonWidth,
            height: buttonHeight
        ))
        copyAllButton.title = "⧉⧉"
        copyAllButton.bezelStyle = .regularSquare
        copyAllButton.isBordered = false
        copyAllButton.font = NSFont.systemFont(ofSize: 12, weight: .medium)
        copyAllButton.target = self
        copyAllButton.action = #selector(copyAllButtonClicked)
        copyAllButton.toolTip = "Gesamten Scrollback-Buffer kopieren"
        copyAllButton.contentTintColor = NSColor.white.withAlphaComponent(0.7)
        
        contentView.addSubview(copyAllButton)
        
        // Paste-Button (clipboard icon) unter dem Copy All-Button
        let pasteButton = NSButton(frame: NSRect(
            x: panelWidth - buttonWidth - rightMargin,
            y: panelHeight - buttonHeight - topMargin - (buttonHeight + verticalSpacing) * 3,
            width: buttonWidth,
            height: buttonHeight
        ))
        pasteButton.title = "📋"
        pasteButton.bezelStyle = .regularSquare
        pasteButton.isBordered = false
        pasteButton.font = NSFont.systemFont(ofSize: 12, weight: .medium)
        pasteButton.target = self
        pasteButton.action = #selector(pasteButtonClicked)
        pasteButton.toolTip = "Text aus Zwischenablage einfügen"
        pasteButton.contentTintColor = NSColor.white.withAlphaComponent(0.7)
        
        contentView.addSubview(pasteButton)
    }
    
    @objc private func closeButtonClicked() {
        hidePanel()
    }
    
    @objc private func copyButtonClicked() {
        guard let terminalVC = terminalViewController else { return }
        
        // Kopiere gesamten Terminal-Buffer (Selection API ist internal in SwiftTerm)
        if terminalVC.copyEntireBuffer() {
            showCopyFeedback("Terminal kopiert")
        } else {
            showCopyFeedback("Nichts zum Kopieren")
        }
    }
    
    @objc private func pasteButtonClicked() {
        guard let terminalVC = terminalViewController else { return }
        
        if let clipboardString = NSPasteboard.general.string(forType: .string) {
            terminalVC.pasteText(clipboardString)
            showCopyFeedback("Eingefügt")
        }
    }
    
    @objc private func copyAllButtonClicked() {
        guard let terminalVC = terminalViewController else { return }
        
        // Kopiere den gesamten Scrollback-Buffer
        if terminalVC.copyFullScrollbackBuffer() {
            showCopyFeedback("Alles kopiert")
        } else {
            showCopyFeedback("Nichts zum Kopieren")
        }
    }
    
    private func copyToPasteboard(_ text: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
    }
    
    private func showCopyFeedback(_ message: String) {
        // Zeigt einen kurzen visuellen Feedback-Text
        guard let contentView = self.contentView else { return }
        
        let feedbackLabel = NSTextField(labelWithString: "✓ \(message)")
        feedbackLabel.font = NSFont.systemFont(ofSize: 11, weight: .medium)
        feedbackLabel.textColor = NSColor.white.withAlphaComponent(0.9)
        feedbackLabel.backgroundColor = NSColor.black.withAlphaComponent(0.6)
        feedbackLabel.alignment = .center
        feedbackLabel.isBezeled = false
        feedbackLabel.wantsLayer = true
        feedbackLabel.layer?.cornerRadius = 4
        
        // Positioniere mittig oben
        let labelWidth: CGFloat = 100
        let labelHeight: CGFloat = 20
        feedbackLabel.frame = NSRect(
            x: (panelWidth - labelWidth) / 2,
            y: panelHeight - 30,
            width: labelWidth,
            height: labelHeight
        )
        
        contentView.addSubview(feedbackLabel)
        
        // Animation: Fade out nach 1.5 Sekunden
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.5
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            feedbackLabel.animator().alphaValue = 0
        }, completionHandler: {
            feedbackLabel.removeFromSuperview()
        })
    }
    
    // MARK: - First Responder
    
    override var canBecomeKey: Bool {
        return true
    }
    
    override var canBecomeMain: Bool {
        return true
    }
    
    // MARK: - Panel Toggle
    
    func togglePanel() {
        if self.isVisible {
            hidePanel()
        } else {
            showPanel()
        }
    }
    
    func showPanel() {
        // Position neu berechnen (Command Palette Style - oben zentriert)
        recalculatePosition()
        
        // Animation: Panel "fallen lassen" von oben
        // Erst an finale Position setzen (unsichtbar)
        self.alphaValue = 0
        
        // App aktivieren damit Focus funktioniert
        NSApp.activate(ignoringOtherApps: true)
        
        // Panel als Key-Window setzen
        self.makeKeyAndOrderFront(nil)
        
        // Eckenradius aktualisieren (falls sich geändert hat)
        applyCornerRadius()
        
        // Animation: Einblenden mit "Fall von oben" Effekt
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.2
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            self.animator().alphaValue = 1.0
        }, completionHandler: {
            // Focus auf Terminal setzen nach Animation
            DispatchQueue.main.async {
                self.makeFirstResponder(self.terminalViewController?.view)
                if let terminalView = self.terminalViewController?.terminalView {
                    self.makeFirstResponder(terminalView)
                }
            }
        })
    }
    
    func hidePanel() {
        // Animation: Ausblenden
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.15
            context.timingFunction = CAMediaTimingFunction(name: .easeIn)
            self.animator().alphaValue = 0
        }, completionHandler: {
            self.orderOut(nil)
            self.alphaValue = 1 // Zurücksetzen für nächstes Einblenden
        })
    }
    
    private func recalculatePosition() {
        guard let screen = NSScreen.main else { return }
        let screenFrame = screen.frame
        let visibleFrame = screen.visibleFrame
        
        // Command Palette Style: Horizontal zentriert auf dem gesamten Bildschirm
        let xPos = (screenFrame.width - panelWidth) / 2 + screenFrame.origin.x
        
        // Vertikal: Oben am Bildschirmrand positionieren (über die Notch hinweg)
        // Das Panel hängt quasi von oben herunter
        let yPos = visibleFrame.height + visibleFrame.origin.y
        
        self.setFrameOrigin(NSPoint(x: xPos, y: yPos))
    }
    
    // MARK: - Corner Radius
    
    /// Wendet den aktuellen Eckenradius auf das Panel an
    func applyCornerRadius() {
        self.contentView?.wantsLayer = true
        self.contentView?.layer?.cornerRadius = cornerRadius
        self.contentView?.layer?.masksToBounds = true
    }
    
    /// Toggle für abgerundete Ecken
    func toggleCornerRadius() {
        let current = UserDefaults.standard.bool(forKey: roundedCornersKey)
        UserDefaults.standard.set(!current, forKey: roundedCornersKey)
        applyCornerRadius()
    }
    
    // MARK: - Mouse Events für Drag
    
    override func mouseDown(with event: NSEvent) {
        // Prüfen ob Klick in Drag-Region ist
        let location = event.locationInWindow
        if let dragRegion = dragRegion, dragRegion.frame.contains(location) {
            self.performWindowDrag(with: event)
        } else {
            super.mouseDown(with: event)
        }
    }
    
    private func performWindowDrag(with event: NSEvent) {
        var initialLocation = self.frame.origin
        let initialMouseLocation = NSEvent.mouseLocation
        
        while let nextEvent = NSApp.nextEvent(matching: .leftMouseDragged, until: Date.distantFuture, inMode: .eventTracking, dequeue: true) {
            let currentMouseLocation = NSEvent.mouseLocation
            let deltaX = currentMouseLocation.x - initialMouseLocation.x
            let deltaY = currentMouseLocation.y - initialMouseLocation.y
            
            let newOrigin = NSPoint(
                x: initialLocation.x + deltaX,
                y: initialLocation.y + deltaY
            )
            self.setFrameOrigin(newOrigin)
        }
    }
    
    override func mouseEntered(with event: NSEvent) {
        NSCursor.crosshair.set()
    }
    
    override func mouseExited(with event: NSEvent) {
        NSCursor.arrow.set()
    }
}
