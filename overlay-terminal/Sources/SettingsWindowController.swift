import AppKit

class SettingsWindowController: NSWindowController {
    
    private var hotkeyConfigurationView: HotkeyConfigurationView?
    private weak var hotkeyManager: HotkeyManager?
    
    init(hotkeyManager: HotkeyManager?) {
        self.hotkeyManager = hotkeyManager
        
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 200),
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
        
        // Title Label
        let titleLabel = NSTextField(labelWithString: "Tastenkombination")
        titleLabel.font = NSFont.boldSystemFont(ofSize: 14)
        titleLabel.frame = NSRect(x: 20, y: 150, width: 360, height: 20)
        contentView.addSubview(titleLabel)
        
        // Hotkey Configuration View
        let (keyCode, modifiers) = hotkeyManager?.getCurrentHotkey() ?? (50, .option)
        hotkeyConfigurationView = HotkeyConfigurationView(
            frame: NSRect(x: 20, y: 60, width: 360, height: 80),
            initialKeyCode: keyCode,
            initialModifiers: modifiers
        )
        hotkeyConfigurationView?.onHotkeyChanged = { [weak self] newKeyCode, newModifiers in
            self?.hotkeyManager?.updateHotkey(keyCode: newKeyCode, modifiers: newModifiers)
        }
        contentView.addSubview(hotkeyConfigurationView!)
        
        // Done Button
        let doneButton = NSButton(frame: NSRect(x: 300, y: 15, width: 80, height: 30))
        doneButton.title = "Fertig"
        doneButton.bezelStyle = .rounded
        doneButton.keyEquivalent = "\r"
        doneButton.target = self
        doneButton.action = #selector(doneButtonClicked)
        contentView.addSubview(doneButton)
        
        window.contentView = contentView
    }
    
    @objc private func doneButtonClicked() {
        close()
    }
    
    override func showWindow(_ sender: Any?) {
        super.showWindow(sender)
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}
