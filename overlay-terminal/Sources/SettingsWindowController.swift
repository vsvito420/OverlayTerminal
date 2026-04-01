import AppKit

class SettingsWindowController: NSWindowController {
    
    private var hotkeyConfigurationView: HotkeyConfigurationView?
    private weak var hotkeyManager: HotkeyManager?
    private weak var terminalPanel: TerminalPanel?
    
    // Window Frame Controls
    private var xTextField: NSTextField?
    private var yTextField: NSTextField?
    private var widthTextField: NSTextField?
    private var heightTextField: NSTextField?
    
    init(hotkeyManager: HotkeyManager?, terminalPanel: TerminalPanel?) {
        self.hotkeyManager = hotkeyManager
        self.terminalPanel = terminalPanel
        
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 380),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "Einstellungen"
        window.center()
        window.isReleasedWhenClosed = false
        
        super.init(window: window)
        
        setupContent()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupContent() {
        guard let window = window else { return }
        
        let contentView = NSView(frame: window.contentView!.bounds)
        contentView.autoresizingMask = [.width, .height]
        
        var currentY: CGFloat = 340
        
        // === Hotkey Section ===
        let hotkeyLabel = NSTextField(labelWithString: "Tastenkombination")
        hotkeyLabel.font = NSFont.boldSystemFont(ofSize: 14)
        hotkeyLabel.frame = NSRect(x: 20, y: currentY, width: 360, height: 20)
        contentView.addSubview(hotkeyLabel)
        
        currentY -= 100
        
        // Hotkey Configuration View
        let (keyCode, modifiers) = hotkeyManager?.getCurrentHotkey() ?? (50, .option)
        hotkeyConfigurationView = HotkeyConfigurationView(
            frame: NSRect(x: 20, y: currentY, width: 360, height: 80),
            initialKeyCode: keyCode,
            initialModifiers: modifiers
        )
        hotkeyConfigurationView?.onHotkeyChanged = { [weak self] newKeyCode, newModifiers in
            self?.hotkeyManager?.updateHotkey(keyCode: newKeyCode, modifiers: newModifiers)
        }
        contentView.addSubview(hotkeyConfigurationView!)
        
        currentY -= 40
        
        // === Window Position & Size Section ===
        let windowLabel = NSTextField(labelWithString: "Fensterposition und -größe")
        windowLabel.font = NSFont.boldSystemFont(ofSize: 14)
        windowLabel.frame = NSRect(x: 20, y: currentY, width: 360, height: 20)
        contentView.addSubview(windowLabel)
        
        currentY -= 35
        
        // X Position
        let xLabel = NSTextField(labelWithString: "X:")
        xLabel.frame = NSRect(x: 20, y: currentY, width: 20, height: 22)
        xLabel.font = NSFont.systemFont(ofSize: 12)
        contentView.addSubview(xLabel)
        
        xTextField = NSTextField(frame: NSRect(x: 45, y: currentY, width: 80, height: 22))
        xTextField?.font = NSFont.systemFont(ofSize: 12)
        xTextField?.stringValue = "0"
        xTextField?.alignment = .right
        contentView.addSubview(xTextField!)
        
        // Y Position
        let yLabel = NSTextField(labelWithString: "Y:")
        yLabel.frame = NSRect(x: 140, y: currentY, width: 20, height: 22)
        yLabel.font = NSFont.systemFont(ofSize: 12)
        contentView.addSubview(yLabel)
        
        yTextField = NSTextField(frame: NSRect(x: 165, y: currentY, width: 80, height: 22))
        yTextField?.font = NSFont.systemFont(ofSize: 12)
        yTextField?.stringValue = "0"
        yTextField?.alignment = .right
        contentView.addSubview(yTextField!)
        
        // Width
        let widthLabel = NSTextField(labelWithString: "Breite:")
        widthLabel.frame = NSRect(x: 260, y: currentY, width: 50, height: 22)
        widthLabel.font = NSFont.systemFont(ofSize: 12)
        contentView.addSubview(widthLabel)
        
        widthTextField = NSTextField(frame: NSRect(x: 315, y: currentY, width: 65, height: 22))
        widthTextField?.font = NSFont.systemFont(ofSize: 12)
        widthTextField?.stringValue = "700"
        widthTextField?.alignment = .right
        contentView.addSubview(widthTextField!)
        
        currentY -= 30
        
        // Height
        let heightLabel = NSTextField(labelWithString: "Höhe:")
        heightLabel.frame = NSRect(x: 20, y: currentY, width: 50, height: 22)
        heightLabel.font = NSFont.systemFont(ofSize: 12)
        contentView.addSubview(heightLabel)
        
        heightTextField = NSTextField(frame: NSRect(x: 75, y: currentY, width: 80, height: 22))
        heightTextField?.font = NSFont.systemFont(ofSize: 12)
        heightTextField?.stringValue = "300"
        heightTextField?.alignment = .right
        contentView.addSubview(heightTextField!)
        
        // Info Label
        let infoLabel = NSTextField(labelWithString: "Y=0 bedeutet oben am Bildschirmrand")
        infoLabel.frame = NSRect(x: 170, y: currentY, width: 210, height: 22)
        infoLabel.font = NSFont.systemFont(ofSize: 10)
        infoLabel.textColor = NSColor.secondaryLabelColor
        contentView.addSubview(infoLabel)
        
        currentY -= 40
        
        // Apply Button
        let applyButton = NSButton(frame: NSRect(x: 20, y: currentY, width: 100, height: 30))
        applyButton.title = "Anwenden"
        applyButton.bezelStyle = .rounded
        applyButton.target = self
        applyButton.action = #selector(applyButtonClicked)
        contentView.addSubview(applyButton)
        
        // Reset Button
        let resetButton = NSButton(frame: NSRect(x: 130, y: currentY, width: 100, height: 30))
        resetButton.title = "Zurücksetzen"
        resetButton.bezelStyle = .rounded
        resetButton.target = self
        resetButton.action = #selector(resetButtonClicked)
        contentView.addSubview(resetButton)
        
        // Save Current Position Button
        let saveButton = NSButton(frame: NSRect(x: 240, y: currentY, width: 140, height: 30))
        saveButton.title = "Aktuelle speichern"
        saveButton.bezelStyle = .rounded
        saveButton.target = self
        saveButton.action = #selector(saveCurrentPosition)
        contentView.addSubview(saveButton)
        
        currentY -= 20
        
        // === Buttons am unteren Rand ===
        // Done Button
        let doneButton = NSButton(frame: NSRect(x: 300, y: 15, width: 80, height: 30))
        doneButton.title = "Fertig"
        doneButton.bezelStyle = .rounded
        doneButton.keyEquivalent = "\r"
        doneButton.target = self
        doneButton.action = #selector(doneButtonClicked)
        contentView.addSubview(doneButton)
        
        // Load saved values
        loadSavedValues()
        
        window.contentView = contentView
    }
    
    private func loadSavedValues() {
        guard let terminalPanel = terminalPanel else { return }
        
        let config = terminalPanel.getWindowFrameConfig()
        xTextField?.stringValue = String(format: "%.0f", config.x)
        yTextField?.stringValue = String(format: "%.0f", config.y)
        widthTextField?.stringValue = String(format: "%.0f", config.width)
        heightTextField?.stringValue = String(format: "%.0f", config.height)
    }
    
    @objc private func applyButtonClicked() {
        guard let terminalPanel = terminalPanel,
              let x = xTextField?.doubleValue,
              let y = yTextField?.doubleValue,
              let width = widthTextField?.doubleValue,
              let height = heightTextField?.doubleValue else { return }
        
        terminalPanel.setWindowFrame(x: x, y: y, width: width, height: height, animated: true)
        
        // Nach dem Anwenden kurz warten und dann zur aktuellen Eingabe scrollen
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            terminalPanel.scrollToCurrentCommandWithBuffer()
        }
    }
    
    @objc private func resetButtonClicked() {
        guard let screen = NSScreen.main else { return }
        let screenFrame = screen.frame
        
        // Standard Command Palette Style Position
        let defaultX = (screenFrame.width - 700) / 2 + screenFrame.origin.x
        let defaultY = screenFrame.height + screenFrame.origin.y
        
        xTextField?.stringValue = String(format: "%.0f", defaultX)
        yTextField?.stringValue = String(format: "%.0f", defaultY)
        widthTextField?.stringValue = "700"
        heightTextField?.stringValue = "300"
        
        // Auch in UserDefaults zurücksetzen
        UserDefaults.standard.set(false, forKey: "TerminalPanel.useCustomFrame")
    }
    
    @objc private func saveCurrentPosition() {
        guard let terminalPanel = terminalPanel else { return }
        
        terminalPanel.saveCurrentFrame()
        loadSavedValues()
    }
    
    @objc private func doneButtonClicked() {
        close()
    }
    
    override func showWindow(_ sender: Any?) {
        super.showWindow(sender)
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        
        // Aktuelle Werte laden
        loadSavedValues()
    }
}
