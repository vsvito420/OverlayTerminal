import AppKit
import SwiftTerm

class TerminalPanel: NSPanel {
    
    private var terminalViewController: TerminalViewController?
    private var dragRegion: NSView?
    
    // Fenster-Dimensionen
    private let panelWidth: CGFloat = 800
    private let panelHeight: CGFloat = 400
    private let dragRegionHeight: CGFloat = 30
    
    init() {
        // Berechne initiale Frame-Position (oben in der Mitte der oberen Bildschirmhälfte)
        let screenFrame = NSScreen.main?.visibleFrame ?? .zero
        let xPos = (screenFrame.width - panelWidth) / 2 + screenFrame.origin.x
        let yPos = screenFrame.height / 2 + screenFrame.origin.y
        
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
    }
    
    private func configurePanel() {
        // Immer im Vordergrund
        self.level = .floating
        
        // Nicht in der Dock-Leiste anzeigen
        self.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        
        // Transparenter Hintergrund
        self.isOpaque = false
        self.backgroundColor = NSColor.black.withAlphaComponent(0.95)
        
        // Keine Titelzeile
        self.titlebarAppearsTransparent = true
        self.titleVisibility = .hidden
        
        // Rahmenslos
        self.styleMask = [.borderless, .nonactivatingPanel]
        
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
        
        let closeButton = NSButton(frame: NSRect(x: panelWidth - 30, y: panelHeight - 25, width: 20, height: 20))
        closeButton.title = "×"
        closeButton.bezelStyle = .regularSquare
        closeButton.isBordered = false
        closeButton.font = NSFont.systemFont(ofSize: 16, weight: .medium)
        closeButton.target = self
        closeButton.action = #selector(closeButtonClicked)
        closeButton.contentTintColor = NSColor.white.withAlphaComponent(0.7)
        
        contentView.addSubview(closeButton)
    }
    
    @objc private func closeButtonClicked() {
        hidePanel()
    }
    
    // MARK: - First Responder
    
    override var canBecomeKey: Bool {
        return true
    }
    
    override var canBecomeMain: Bool {
        return false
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
        // Position neu berechnen (kann sich geändert haben)
        recalculatePosition()
        self.makeKeyAndOrderFront(nil)
        
        // WICHTIG: Focus auf Terminal setzen damit Eingaben funktionieren
        DispatchQueue.main.async {
            self.makeFirstResponder(self.terminalViewController?.view)
        }
    }
    
    func hidePanel() {
        self.orderOut(nil)
    }
    
    private func recalculatePosition() {
        guard let screen = NSScreen.main else { return }
        let screenFrame = screen.visibleFrame
        
        let xPos = (screenFrame.width - panelWidth) / 2 + screenFrame.origin.x
        let yPos = screenFrame.height / 2 + screenFrame.origin.y
        
        self.setFrameOrigin(NSPoint(x: xPos, y: yPos))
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
