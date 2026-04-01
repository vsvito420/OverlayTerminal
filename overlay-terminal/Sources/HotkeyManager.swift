import AppKit
import HotKey

class HotkeyManager {
    
    private var hotKey: HotKey?
    private weak var terminalPanel: TerminalPanel?
    
    // UserDefaults Keys
    private let hotkeyKeyCodeKey = "overlayTerminal.hotkeyKeyCode"
    private let hotkeyModifiersKey = "overlayTerminal.hotkeyModifiers"
    
    // MARK: - Initialization
    
    init(terminalPanel: TerminalPanel?) {
        self.terminalPanel = terminalPanel
    }
    
    // MARK: - Hotkey Registration
    
    func registerHotkey() {
        let (keyCode, modifiers) = loadHotkeyFromDefaults()
        setupHotkey(keyCode: keyCode, modifiers: modifiers)
        print("Hotkey registriert: \(HotkeyManager.modifierString(modifiers)) + \(HotkeyManager.keyString(keyCode))")
    }
    
    func updateHotkey(keyCode: UInt32, modifiers: NSEvent.ModifierFlags) {
        saveHotkeyToDefaults(keyCode: keyCode, modifiers: modifiers)
        setupHotkey(keyCode: keyCode, modifiers: modifiers)
    }
    
    private func setupHotkey(keyCode: UInt32, modifiers: NSEvent.ModifierFlags) {
        hotKey = nil // Alten Hotkey entfernen
        
        guard let key = Key(carbonKeyCode: keyCode) else {
            print("Fehler: Ungültiger Key Code \(keyCode)")
            return
        }
        
        let hotKeyModifiers = modifiers.toHotKeyModifiers()
        
        hotKey = HotKey(key: key, modifiers: hotKeyModifiers, keyDownHandler: { [weak self] in
            self?.handleHotkeyPressed()
        })
    }
    
    func unregisterHotkey() {
        hotKey = nil
    }
    
    // MARK: - Hotkey Handler
    
    private func handleHotkeyPressed() {
        terminalPanel?.togglePanel()
    }
    
    // MARK: - UserDefaults Persistence
    
    private func loadHotkeyFromDefaults() -> (UInt32, NSEvent.ModifierFlags) {
        let defaults = UserDefaults.standard
        
        // Standard: Option (⌥) + Grave (`)
        let defaultKeyCode: UInt32 = 50 // Grave key
        let defaultModifiers: NSEvent.ModifierFlags = .option
        
        let keyCode = defaults.object(forKey: hotkeyKeyCodeKey) as? UInt32 ?? defaultKeyCode
        let modifiersRaw = defaults.integer(forKey: hotkeyModifiersKey)
        let modifiers = NSEvent.ModifierFlags(rawValue: UInt(modifiersRaw))
        
        return (keyCode, modifiers.isEmpty ? defaultModifiers : modifiers)
    }
    
    private func saveHotkeyToDefaults(keyCode: UInt32, modifiers: NSEvent.ModifierFlags) {
        let defaults = UserDefaults.standard
        defaults.set(keyCode, forKey: hotkeyKeyCodeKey)
        defaults.set(modifiers.rawValue, forKey: hotkeyModifiersKey)
        defaults.synchronize()
    }
    
    // MARK: - Current Hotkey Info
    
    func getCurrentHotkey() -> (keyCode: UInt32, modifiers: NSEvent.ModifierFlags) {
        return loadHotkeyFromDefaults()
    }
    
    // MARK: - Helper
    
    static func modifierString(_ modifiers: NSEvent.ModifierFlags) -> String {
        var result = ""
        if modifiers.contains(.command) { result += "⌘" }
        if modifiers.contains(.option) { result += "⌥" }
        if modifiers.contains(.control) { result += "⌃" }
        if modifiers.contains(.shift) { result += "⇧" }
        return result.isEmpty ? "—" : result
    }
    
    static func keyString(_ keyCode: UInt32) -> String {
        guard let key = Key(carbonKeyCode: keyCode) else {
            return "?"
        }
        return key.description
    }
}

// MARK: - Modifier Extension

extension NSEvent.ModifierFlags {
    func toHotKeyModifiers() -> [Key.Modifier] {
        var result: [Key.Modifier] = []
        if contains(.command) { result.append(.command) }
        if contains(.option) { result.append(.option) }
        if contains(.control) { result.append(.control) }
        if contains(.shift) { result.append(.shift) }
        return result
    }
}
