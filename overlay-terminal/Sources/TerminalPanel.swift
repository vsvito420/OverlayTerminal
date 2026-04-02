import AppKit
import SwiftTerm

class TerminalPanel: NSPanel {
    
    private var terminalViewController: TerminalViewController?
    private var dragRegion: NSView?
    private var bottomToolbar: NSView?
    
    // Fenster-Dimensionen (Command Palette Style)
    private let panelWidth: CGFloat = 700
    private let panelHeight: CGFloat = 300
    private let dragRegionHeight: CGFloat = 30
    private let bottomToolbarHeight: CGFloat = 32
    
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
        
        // DEBUG: Prüfe StyleMask
        #if DEBUG
        print("Initiale StyleMask: \(self.styleMask)")
        #endif
        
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
        // - canJoinAllSpaces: Fenster erscheint in allen Spaces
        // - fullScreenAuxiliary: Wichtig für randlose Positionierung über der Menu Bar
        self.collectionBehavior = [.fullScreenAuxiliary, .stationary, .canJoinAllSpaces]
        
        // Transparenter Hintergrund (70% opaque = 30% transparent - angenehmerer Effekt)
        self.isOpaque = false
        self.backgroundColor = NSColor.black.withAlphaComponent(0.70)
        
        // Schatten aktivieren
        self.hasShadow = true
        
        // Keine Titelzeile
        self.titlebarAppearsTransparent = true
        self.titleVisibility = .hidden
        
        // StyleMask NICHT überschreiben - die Flags aus init() beibehalten
        // Dies ist wichtig für:
        // - nonactivatingPanel: Verhindert Auto-Aktivierung
        // - hudWindow: HUD-Style für das Terminal
        
        // Focus-Verhalten optimieren
        self.becomesKeyOnlyIfNeeded = false
        self.hidesOnDeactivate = false
        
        // Initial versteckt
        self.orderOut(nil)
        
        // DEBUG: Prüfe StyleMask nach Konfiguration
        #if DEBUG
        print("StyleMask nach configurePanel: \(self.styleMask)")
        #endif
    }
    
    private func setupContent() {
        // Terminal View Controller erstellen und einbetten
        terminalViewController = TerminalViewController()
        self.contentViewController = terminalViewController
        
        // Terminal-View füllt das gesamte Panel (kein Bottom-Toolbar mehr)
        DispatchQueue.main.async { [weak self] in
            guard let self = self,
                  let terminalView = self.terminalViewController?.view else { return }
            terminalView.frame = NSRect(
                x: 0,
                y: 0,
                width: self.panelWidth,
                height: self.panelHeight
            )
            terminalView.autoresizingMask = [.width, .height]
            
            // Corner Radius erneut anwenden (nach View-Änderung)
            self.applyCornerRadius()
        }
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
        
        // TEMPORÄR: Bottom Toolbar auskommentiert um Problem zu isolieren
        // setupBottomToolbar()
    }
    
    private func setupBottomToolbar() {
        guard let contentView = self.contentView else { return }
        
        // Bottom Toolbar-Container (dunkler Balken am unteren Rand)
        let toolbarHeight = bottomToolbarHeight
        let toolbarY: CGFloat = 0
        
        bottomToolbar?.wantsLayer = true
        bottomToolbar?.layer?.backgroundColor = NSColor.black.withAlphaComponent(0.3).cgColor
        
        contentView.addSubview(bottomToolbar!)
        
        // Buttons in der Toolbar (rechts ausgerichtet)
        let buttonSize: CGFloat = 24
        let buttonSpacing: CGFloat = 8
        let rightMargin: CGFloat = 12
        var currentX = panelWidth - rightMargin - buttonSize
        
        // Debug: Frame prüfen
        #if DEBUG
        print("Panel-Frame: \(self.frame)")
        print("bottomToolbar-Frame: \(bottomToolbar?.frame)")
        #endif
        
        // Close-Button (×)
        let closeButton = NSButton(frame: NSRect(
            x: currentX,
            y: (toolbarHeight - buttonSize) / 2,
            width: buttonSize,
            height: buttonSize
        ))
        closeButton.title = "×"
        closeButton.bezelStyle = .regularSquare
        closeButton.isBordered = false
        closeButton.font = NSFont.systemFont(ofSize: 16, weight: .medium)
        closeButton.target = self
        closeButton.action = #selector(closeButtonClicked)
        closeButton.contentTintColor = NSColor.white.withAlphaComponent(0.8)
        bottomToolbar?.addSubview(closeButton)
        
        // Copy All-Button (📋)
        currentX -= buttonSize + buttonSpacing
        let copyAllButton = NSButton(frame: NSRect(
            x: currentX,
            y: (toolbarHeight - buttonSize) / 2,
            width: buttonSize,
            height: buttonSize
        ))
        copyAllButton.title = "⧉"
        copyAllButton.bezelStyle = .regularSquare
        copyAllButton.isBordered = false
        copyAllButton.font = NSFont.systemFont(ofSize: 14, weight: .medium)
        copyAllButton.target = self
        copyAllButton.action = #selector(copyAllButtonClicked)
        copyAllButton.toolTip = "Alles kopieren"
        copyAllButton.contentTintColor = NSColor.white.withAlphaComponent(0.8)
        bottomToolbar?.addSubview(copyAllButton)
        
        // Paste-Button (📋)
        currentX -= buttonSize + buttonSpacing
        let pasteButton = NSButton(frame: NSRect(
            x: currentX,
            y: (toolbarHeight - buttonSize) / 2,
            width: buttonSize,
            height: buttonSize
        ))
        pasteButton.title = "📋"
        pasteButton.bezelStyle = .regularSquare
        pasteButton.isBordered = false
        pasteButton.font = NSFont.systemFont(ofSize: 12, weight: .medium)
        pasteButton.target = self
        pasteButton.action = #selector(pasteButtonClicked)
        pasteButton.toolTip = "Einfügen"
        pasteButton.contentTintColor = NSColor.white.withAlphaComponent(0.8)
        bottomToolbar?.addSubview(pasteButton)
        
        // Settings-Button (⚙)
        currentX -= buttonSize + buttonSpacing
        let settingsButton = NSButton(frame: NSRect(
            x: currentX,
            y: (toolbarHeight - buttonSize) / 2,
            width: buttonSize,
            height: buttonSize
        ))
        settingsButton.title = "⚙"
        settingsButton.bezelStyle = .regularSquare
        settingsButton.isBordered = false
        settingsButton.font = NSFont.systemFont(ofSize: 14, weight: .medium)
        settingsButton.target = self
        settingsButton.action = #selector(settingsButtonClicked)
        settingsButton.toolTip = "Einstellungen"
        settingsButton.contentTintColor = NSColor.white.withAlphaComponent(0.8)
        bottomToolbar?.addSubview(settingsButton)
    }
    
    @objc private func settingsButtonClicked() {
        // Öffnet die Settings
        if let appDelegate = NSApp.delegate as? AppDelegate {
            appDelegate.openSettings()
        }
    }
    
    @objc private func closeButtonClicked() {
        hidePanel()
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
        
        // Animation: 1.2 Sekunden sichtbar, dann in 0.4 Sekunden ausblenden
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = 0.4
                context.timingFunction = CAMediaTimingFunction(name: .easeOut)
                feedbackLabel.animator().alphaValue = 0
            }, completionHandler: {
                feedbackLabel.removeFromSuperview()
            })
        }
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
            // Focus auf Terminal setzen nach Animation mit neuer ensureFirstResponder Methode
            DispatchQueue.main.async {
                self.terminalViewController?.ensureFirstResponder()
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
    
    // MARK: - Window Frame Settings
    
    /// UserDefaults Keys für Fensterposition und -größe
    private let windowXKey = "TerminalPanel.windowX"
    private let windowYKey = "TerminalPanel.windowY"
    private let windowWidthKey = "TerminalPanel.windowWidth"
    private let windowHeightKey = "TerminalPanel.windowHeight"
    private let useCustomFrameKey = "TerminalPanel.useCustomFrame"
    
    /// Speichert die aktuelle Fensterposition und -größe in UserDefaults
    func saveCurrentFrame() {
        let frame = self.frame
        UserDefaults.standard.set(frame.origin.x, forKey: windowXKey)
        UserDefaults.standard.set(frame.origin.y, forKey: windowYKey)
        UserDefaults.standard.set(frame.width, forKey: windowWidthKey)
        UserDefaults.standard.set(frame.height, forKey: windowHeightKey)
        UserDefaults.standard.set(true, forKey: useCustomFrameKey)
    }
    
    /// Setzt das Fenster auf die gespeicherte oder angegebene Position/Größe
    func setWindowFrame(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat, animated: Bool = true) {
        let newFrame = NSRect(x: x, y: y, width: width, height: height)
        
        if animated {
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = 0.2
                context.timingFunction = CAMediaTimingFunction(name: .easeOut)
                self.animator().alphaValue = self.alphaValue
            }, completionHandler: {
                self.setFrame(newFrame, display: true)
            })
        } else {
            self.setFrame(newFrame, display: true)
        }
        
        // Speichere die neue Position
        UserDefaults.standard.set(x, forKey: windowXKey)
        UserDefaults.standard.set(y, forKey: windowYKey)
        UserDefaults.standard.set(width, forKey: windowWidthKey)
        UserDefaults.standard.set(height, forKey: windowHeightKey)
        UserDefaults.standard.set(true, forKey: useCustomFrameKey)
    }
    
    /// Setzt das Fenster auf die gespeicherte Position/Größe aus UserDefaults
    func applySavedFrame() {
        let useCustom = UserDefaults.standard.bool(forKey: useCustomFrameKey)
        guard useCustom else { return }
        
        let x = UserDefaults.standard.double(forKey: windowXKey)
        let y = UserDefaults.standard.double(forKey: windowYKey)
        let width = UserDefaults.standard.double(forKey: windowWidthKey)
        let height = UserDefaults.standard.double(forKey: windowHeightKey)
        
        if x != 0 || y != 0 || width != 0 || height != 0 {
            let newFrame = NSRect(x: x, y: y, width: width, height: height)
            self.setFrame(newFrame, display: true)
        }
    }
    
    /// Gibt die aktuelle Frame-Konfiguration zurück
    func getWindowFrameConfig() -> (x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) {
        let x = UserDefaults.standard.double(forKey: windowXKey)
        let y = UserDefaults.standard.double(forKey: windowYKey)
        let width = UserDefaults.standard.double(forKey: windowWidthKey)
        let height = UserDefaults.standard.double(forKey: windowHeightKey)
        
        // Wenn keine gespeicherten Werte, verwende Standard-Werte
        if x == 0 && y == 0 && width == 0 && height == 0 {
            let screenFrame = NSScreen.main?.frame ?? .zero
            return (
                x: (screenFrame.width - panelWidth) / 2 + screenFrame.origin.x,
                y: screenFrame.height + screenFrame.origin.y,
                width: panelWidth,
                height: panelHeight
            )
        }
        
        return (x, y, width, height)
    }
    
    /// Positioniert das Fenster so, dass die aktuelle Kommandozeile mit Puffer oben sichtbar ist
    func scrollToCurrentCommandWithBuffer() {
        // Das Terminal zeigt automatisch die aktuelle Eingabezeile
        // Bei Bedarf könnte hier zusätzliche Logik implementiert werden
        terminalViewController?.ensureFirstResponder()
    }
}
