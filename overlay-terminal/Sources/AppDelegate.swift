import AppKit
import HotKey

class AppDelegate: NSObject, NSApplicationDelegate {
    
    private var terminalPanel: TerminalPanel?
    private var hotkeyManager: HotkeyManager?
    private var statusItem: NSStatusItem?
    private var settingsWindowController: SettingsWindowController?
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Terminal Panel erstellen
        terminalPanel = TerminalPanel()
        
        // Hotkey Manager initialisieren mit Referenz zum Panel für Toggle-Funktionalität
        hotkeyManager = HotkeyManager(terminalPanel: terminalPanel)
        
        // Hotkey registrieren
        hotkeyManager?.registerHotkey()
        
        // Menu Bar Icon erstellen
        setupStatusItem()
        
        // Debug: Print instruction
        print("OverlayTerminal gestartet.")
        let (keyCode, modifiers) = hotkeyManager?.getCurrentHotkey() ?? (50, .option)
        print("Drücke \(HotkeyManager.modifierString(modifiers)) + \(HotkeyManager.keyString(keyCode)) um das Terminal zu toggeln.")
    }
    
    func applicationWillTerminate(_ notification: Notification) {
        hotkeyManager?.unregisterHotkey()
    }
    
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return false
    }
    
    // MARK: - Menu Bar Icon
    
    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        if let button = statusItem?.button {
            // Terminal-Icon verwenden (oder ein einfaches Symbol)
            if let image = NSImage(systemSymbolName: "terminal", accessibilityDescription: "Overlay Terminal") {
                image.isTemplate = true
                button.image = image
            } else {
                button.title = "OT"
            }
            button.toolTip = "Overlay Terminal"
        }
        
        // Menu erstellen
        let menu = NSMenu()
        
        // Settings
        let settingsItem = NSMenuItem(
            title: "Einstellungen...",
            action: #selector(openSettings),
            keyEquivalent: ","
        )
        settingsItem.target = self
        menu.addItem(settingsItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Quit
        let quitItem = NSMenuItem(
            title: "Beenden",
            action: #selector(quitApp),
            keyEquivalent: "q"
        )
        quitItem.target = self
        menu.addItem(quitItem)
        
        statusItem?.menu = menu
    }
    
    @objc private func openSettings() {
        if settingsWindowController == nil {
            settingsWindowController = SettingsWindowController(hotkeyManager: hotkeyManager)
        }
        settingsWindowController?.showWindow(nil)
    }
    
    @objc private func quitApp() {
        NSApp.terminate(nil)
    }
}
