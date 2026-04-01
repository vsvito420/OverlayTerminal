import AppKit
import HotKey

class AppDelegate: NSObject, NSApplicationDelegate {
    
    private var terminalPanel: TerminalPanel?
    private var hotkeyManager: HotkeyManager?
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Terminal Panel erstellen
        terminalPanel = TerminalPanel()
        
        // Hotkey Manager initialisieren mit Referenz zum Panel für Toggle-Funktionalität
        hotkeyManager = HotkeyManager(terminalPanel: terminalPanel)
        
        // Hotkey registrieren
        hotkeyManager?.registerHotkey()
        
        // Debug: Print instruction
        print("OverlayTerminal gestartet.")
        print("Drücke Alt (⌥) + Akzent-Taste (´/`) um das Terminal zu toggeln.")
    }
    
    func applicationWillTerminate(_ notification: Notification) {
        hotkeyManager?.unregisterHotkey()
    }
    
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return false
    }
}
