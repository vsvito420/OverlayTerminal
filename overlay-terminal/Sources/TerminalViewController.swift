import AppKit
import SwiftTerm

// Notification für Copy-Fertigstellung
extension Notification.Name {
    static let terminalCopyCompleted = Notification.Name("terminalCopyCompleted")
}

class TerminalViewController: NSViewController, LocalProcessTerminalViewDelegate {
    
    // Public accessor für terminalView (für Focus-Setzung in TerminalPanel)
    var terminalView: LocalProcessTerminalView! {
        return self.view as? LocalProcessTerminalView
    }
    
    // Speichert den Terminal-Buffer für Copy-Funktion
    private var terminalBuffer: String = ""
    
    // Event-Monitor für Tastenkombinationen
    private var eventMonitor: Any?
    
    override func loadView() {
        // Terminal View erstellen - initiale Größe, wird später in TerminalPanel angepasst
        let termView = LocalProcessTerminalView(frame: NSRect(x: 0, y: 0, width: 800, height: 400))
        self.view = termView
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        configureView()
        configureTerminal()
    }
    
    private func configureView() {
        // View komplett transparent - der Panel-Hintergrund wird vom Terminal-Panel gehandhabt
        view.wantsLayer = true
        view.layer?.backgroundColor = NSColor.clear.cgColor
    }
    
    private func configureTerminal() {
        guard let terminalView = terminalView else { return }
        
        // Delegate setzen
        terminalView.processDelegate = self
        
        // Automatisches Resizing
        terminalView.autoresizingMask = [.width, .height]
        
        // Farben konfigurieren - mit hoher Transparenz
        terminalView.nativeForegroundColor = NSColor.white
        terminalView.nativeBackgroundColor = NSColor.clear // Transparent damit Layer-Farbe durchscheint
        terminalView.caretColor = NSColor.green
        
        // Terminal-View transparent machen
        terminalView.wantsLayer = true
        terminalView.layer?.backgroundColor = NSColor.clear.cgColor
        
        // Option als Meta-Key für ESC
        terminalView.optionAsMetaKey = true
    }
    
    override func viewDidAppear() {
        super.viewDidAppear()
        guard let terminalView = terminalView else { return }
        
        // Environment mit korrektem PATH erstellen
        // SwiftTerm startet standardmäßig /bin/bash ohne Login-Flags,
        // daher müssen wir den PATH manuell setzen und zsh als Login-Shell starten
        var environment = Terminal.getEnvironmentVariables()
        
        // PATH mit allen wichtigen Verzeichnissen setzen (ifconfig liegt in /usr/sbin)
        if let pathIndex = environment.firstIndex(where: { $0.hasPrefix("PATH=") }) {
            environment[pathIndex] = "PATH=/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:/usr/local/sbin"
        } else {
            environment.append("PATH=/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:/usr/local/sbin")
        }
        
        // Shell-Prozess starten als Login-Shell (-l) damit /etc/zprofile und ~/.zshrc geladen werden
        terminalView.startProcess(
            executable: "/bin/zsh",
            args: ["-l"],
            environment: environment,
            currentDirectory: NSHomeDirectory()
        )
        
        // Event-Monitor für Cmd+C und Cmd+V installieren
        installEventMonitor()
    }
    
    /// Setzt den First Responder explizit - aufrufbar nach dem Panel angezeigt wird
    func ensureFirstResponder() {
        guard let terminalView = terminalView,
              let window = self.view.window else {
            #if DEBUG
            print("Fehler: Kein TerminalView oder Window verfügbar")
            #endif
            return
        }
        
        // Prüfe ob das Fenster das Key-Window ist
        if window.isKeyWindow {
            let success = window.makeFirstResponder(terminalView)
            #if DEBUG
            print("First Responder gesetzt: \(success)")
            #endif
        } else {
            #if DEBUG
            print("Fenster ist nicht Key-Window, mache es zum Key-Window...")
            #endif
            window.makeKeyAndOrderFront(nil)
            // Kurzer Delay um sicherzustellen, dass das Fenster key wird
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                let success = window.makeFirstResponder(terminalView)
                #if DEBUG
                print("First Responder nach Key-Window: \(success)")
                #endif
            }
        }
    }
    
    private func installEventMonitor() {
        // Event-Monitor für Tastenkombinationen wenn dieses Fenster aktiv ist
        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self,
                  self.view.window?.isKeyWindow == true else { return event }
            
            // Cmd+C: Copy entire buffer to clipboard (Selection API ist internal in SwiftTerm)
            if event.modifierFlags.contains(.command) && event.charactersIgnoringModifiers == "c" {
                if self.copyEntireBuffer() {
                    NotificationCenter.default.post(name: .terminalCopyCompleted, object: nil)
                    return nil // Event konsumiert
                }
            }
            
            // Cmd+V: Paste from clipboard
            if event.modifierFlags.contains(.command) && event.charactersIgnoringModifiers == "v" {
                self.pasteFromClipboard()
                return nil // Event konsumiert
            }
            
            return event
        }
    }
    
    private func pasteFromClipboard() {
        guard let terminalView = terminalView else { return }
        
        if let clipboardString = NSPasteboard.general.string(forType: .string) {
            // Verwende send() um Text an den Prozess zu senden
            let data = ArraySlice(clipboardString.utf8)
            self.send(source: terminalView, data: data)
        }
    }
    
    /// Send data to terminal - реализация LocalProcessTerminalViewDelegate
    private func send(source: LocalProcessTerminalView, data: ArraySlice<UInt8>) {
        // Diese Methode leitet die Daten an den internen Prozess weiter
        // LocalProcessTerminalView.send() ist die interne Implementation
        source.send(data: data)
    }
    
    override func viewWillDisappear() {
        super.viewWillDisappear()
        // Responder-Kette zurücksetzen wenn das Panel versteckt wird
        self.view.window?.resetCursorRects()
        
        // Event-Monitor entfernen
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
    }
    
    // MARK: - LocalProcessTerminalViewDelegate
    
    func sizeChanged(source: LocalProcessTerminalView, newCols: Int, newRows: Int) {
        // Größenänderung ignorieren
    }
    
    func setTerminalTitle(source: LocalProcessTerminalView, title: String) {
        // Titel setzen wenn nötig
    }
    
    func hostCurrentDirectoryUpdate(source: TerminalView, directory: String?) {
        // Working directory Update ignorieren
    }
    
    func processTerminated(source: TerminalView, exitCode: Int32?) {
        // Wenn Prozess beendet wird, Panel schließen
        DispatchQueue.main.async {
            self.view.window?.close()
        }
    }
    
    // MARK: - Paste-Funktion
    
    /// Fügt Text in das Terminal ein
    func pasteText(_ text: String) {
        guard let terminalView = terminalView else { return }
        
        // Text an den Prozess senden
        let data = ArraySlice(text.utf8)
        terminalView.send(data: data)
    }
    
    // MARK: - Copy-Funktion
    
    /// Gibt den gesamten Terminal-Text zurück (Scrollback-Buffer)
    func getTerminalText() -> String {
        guard let terminalView = terminalView,
              let terminal = terminalView.terminal else {
            return ""
        }
        
        var result = ""
        let buffer = terminal.buffer
        let rows = terminal.rows
        let yOffset = buffer.yDisp // Scroll offset
        
        // Iteriere durch alle sichtbaren Zeilen
        for row in 0..<rows {
            let absoluteRow = row + yOffset
            if let line = terminal.getScrollInvariantLine(row: absoluteRow) {
                let lineText = line.translateToString(trimRight: true)
                if !lineText.isEmpty {
                    result += lineText + "\n"
                }
            }
        }
        
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    /// Kopiert den gesamten Terminal-Buffer in die Zwischenablage
    /// Da die Selection-API internal ist, kopieren wir den gesamten sichtbaren Buffer
    func copyEntireBuffer() -> Bool {
        let text = getTerminalText()
        if !text.isEmpty {
            copyToPasteboard(text)
            return true
        }
        return false
    }
    
    // MARK: - Copy All (Full Scrollback Buffer)
    
    /// Gibt den gesamten Scrollback-Buffer zurück (alle Zeilen, nicht nur sichtbare)
    func getFullScrollbackBuffer() -> String {
        guard let terminalView = terminalView,
              let terminal = terminalView.terminal else {
            return ""
        }
        
        // Verwende getBufferAsData() um den gesamten Buffer zu holen
        let data = terminal.getBufferAsData()
        return String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }
    
    /// Kopiert den gesamten Scrollback-Buffer in die Zwischenablage
    func copyFullScrollbackBuffer() -> Bool {
        let text = getFullScrollbackBuffer()
        if !text.isEmpty {
            copyToPasteboard(text)
            return true
        }
        return false
    }
    
    private func copyToPasteboard(_ text: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
    }
}
