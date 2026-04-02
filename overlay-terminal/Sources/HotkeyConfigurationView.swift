import AppKit

class HotkeyConfigurationView: NSView {
    
    var onHotkeyChanged: ((UInt32, NSEvent.ModifierFlags) -> Void)?
    
    private var currentKeyCode: UInt16 = 50
    private var currentModifiers: NSEvent.ModifierFlags = .option
    
    private var isRecording = false
    private var eventMonitor: Any?

    private let keyLabel = NSTextField(labelWithString: "Taste:")
    private let keyField = NSTextField()
    private let recordButton = NSButton()
    
    private let modifierLabel = NSTextField(labelWithString: "Modifier:")
    private let cmdCheckbox = NSButton(checkboxWithTitle: "⌘ Command", target: nil, action: nil)
    private let optCheckbox = NSButton(checkboxWithTitle: "⌥ Option", target: nil, action: nil)
    private let ctrlCheckbox = NSButton(checkboxWithTitle: "⌃ Control", target: nil, action: nil)
    private let shiftCheckbox = NSButton(checkboxWithTitle: "⇧ Shift", target: nil, action: nil)
    
    private let currentHotkeyLabel = NSTextField(labelWithString: "")
    
    init(frame: NSRect, initialKeyCode: UInt32, initialModifiers: NSEvent.ModifierFlags) {
        super.init(frame: frame)
        self.currentKeyCode = UInt16(initialKeyCode)
        self.currentModifiers = initialModifiers
        setupUI()
        updateDisplay()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupUI() {
        // Key Label
        keyLabel.frame = NSRect(x: 0, y: 55, width: 60, height: 20)
        addSubview(keyLabel)
        
        // Key Field (shows current key)
        keyField.frame = NSRect(x: 60, y: 55, width: 100, height: 24)
        keyField.isEditable = false
        keyField.isSelectable = false
        keyField.alignment = .center
        keyField.stringValue = HotkeyManager.keyString(UInt32(currentKeyCode))
        addSubview(keyField)
        
        // Record Button
        recordButton.frame = NSRect(x: 170, y: 53, width: 100, height: 28)
        recordButton.title = "Aufnehmen"
        recordButton.bezelStyle = .rounded
        recordButton.target = self
        recordButton.action = #selector(recordButtonClicked)
        addSubview(recordButton)
        
        // Modifier Label
        modifierLabel.frame = NSRect(x: 0, y: 25, width: 60, height: 20)
        addSubview(modifierLabel)
        
        // Modifier Checkboxes
        cmdCheckbox.frame = NSRect(x: 60, y: 25, width: 100, height: 20)
        cmdCheckbox.target = self
        cmdCheckbox.action = #selector(modifierChanged)
        addSubview(cmdCheckbox)
        
        optCheckbox.frame = NSRect(x: 160, y: 25, width: 80, height: 20)
        optCheckbox.target = self
        optCheckbox.action = #selector(modifierChanged)
        addSubview(optCheckbox)
        
        ctrlCheckbox.frame = NSRect(x: 240, y: 25, width: 80, height: 20)
        ctrlCheckbox.target = self
        ctrlCheckbox.action = #selector(modifierChanged)
        addSubview(ctrlCheckbox)
        
        shiftCheckbox.frame = NSRect(x: 320, y: 25, width: 80, height: 20)
        shiftCheckbox.target = self
        shiftCheckbox.action = #selector(modifierChanged)
        addSubview(shiftCheckbox)
        
        // Current Hotkey Display
        currentHotkeyLabel.frame = NSRect(x: 0, y: 0, width: 400, height: 16)
        currentHotkeyLabel.font = NSFont.systemFont(ofSize: 11)
        currentHotkeyLabel.textColor = .secondaryLabelColor
        addSubview(currentHotkeyLabel)
        
        updateModifierCheckboxes()
    }
    
    private func updateDisplay() {
        keyField.stringValue = HotkeyManager.keyString(UInt32(currentKeyCode))
        let modString = HotkeyManager.modifierString(currentModifiers)
        currentHotkeyLabel.stringValue = "Aktuelle Tastenkombination: \(modString) + \(keyField.stringValue)"
    }
    
    private func updateModifierCheckboxes() {
        cmdCheckbox.state = currentModifiers.contains(.command) ? .on : .off
        optCheckbox.state = currentModifiers.contains(.option) ? .on : .off
        ctrlCheckbox.state = currentModifiers.contains(.control) ? .on : .off
        shiftCheckbox.state = currentModifiers.contains(.shift) ? .on : .off
    }
    
    @objc private func recordButtonClicked() {
        if isRecording {
            stopRecording()
        } else {
            startRecording()
        }
    }
    
    private func startRecording() {
        isRecording = true
        recordButton.title = "Drücke Taste..."
        keyField.stringValue = "?"

        // Alten Monitor entfernen, falls noch aktiv
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }

        // Token speichern, damit der Monitor beim Stoppen entfernt werden kann
        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handleKeyEvent(event)
            return nil // Consume the event
        }
    }

    private func stopRecording() {
        isRecording = false
        recordButton.title = "Aufnehmen"

        // Event-Monitor entfernen
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
    }
    
    private func handleKeyEvent(_ event: NSEvent) {
        guard isRecording else { return }
        
        currentKeyCode = event.keyCode
        
        // Update display
        keyField.stringValue = HotkeyManager.keyString(UInt32(currentKeyCode))
        stopRecording()
        
        // Notify change
        notifyHotkeyChanged()
    }
    
    @objc private func modifierChanged(_ sender: NSButton) {
        var newModifiers: NSEvent.ModifierFlags = []
        
        if cmdCheckbox.state == .on { newModifiers.insert(.command) }
        if optCheckbox.state == .on { newModifiers.insert(.option) }
        if ctrlCheckbox.state == .on { newModifiers.insert(.control) }
        if shiftCheckbox.state == .on { newModifiers.insert(.shift) }
        
        currentModifiers = newModifiers
        updateDisplay()
        notifyHotkeyChanged()
    }
    
    private func notifyHotkeyChanged() {
        updateDisplay()
        onHotkeyChanged?(UInt32(currentKeyCode), currentModifiers)
    }
    
    override var acceptsFirstResponder: Bool {
        return true
    }
    
    override func resignFirstResponder() -> Bool {
        if isRecording {
            stopRecording()
        }
        return super.resignFirstResponder()
    }
}
