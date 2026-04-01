import AppKit
import SwiftTerm

class TerminalViewController: NSViewController, LocalProcessTerminalViewDelegate {
    
    // Public accessor für terminalView (für Focus-Setzung in TerminalPanel)
    var terminalView: LocalProcessTerminalView! {
        return self.view as? LocalProcessTerminalView
    }
    
    // Speichert den Terminal-Buffer für Copy-Funktion
    private var terminalBuffer: String = ""
    
    override func loadView() {
        // Terminal View mit Frame erstellen
        let termView = LocalProcessTerminalView(frame: NSRect(x: 0, y: 0, width: 800, height: 400))
        self.view = termView
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        configureView()
        configureTerminal()
    }
    
    private func configureView() {
        // View mit Transparenz konfigurieren
        view.wantsLayer = true
        view.layer?.backgroundColor = NSColor.black.withAlphaComponent(0.70).cgColor
        
        // Vibrancy-Effekt für macOS Native Look hinzufügen
        let visualEffect = NSVisualEffectView(frame: view.bounds)
        visualEffect.material = .hudWindow
        visualEffect.blendingMode = .behindWindow
        visualEffect.state = .active
        visualEffect.alphaValue = 0.85 // Subtiler Effekt
        visualEffect.autoresizingMask = [.width, .height]
        view.addSubview(visualEffect, positioned: .below, relativeTo: nil)
        
        // Terminal-View über den Vibrancy-Effekt legen
        view.layer?.backgroundColor = NSColor.clear.cgColor
    }
    
    private func configureTerminal() {
        guard let terminalView = terminalView else { return }
        
        // Delegate setzen
        terminalView.processDelegate = self
        
        // Automatisches Resizing
        terminalView.autoresizingMask = [.width, .height]
        
        // Farben konfigurieren
        terminalView.nativeForegroundColor = .white
        terminalView.nativeBackgroundColor = .clear // Transparent damit Layer-Farbe durchscheint
        terminalView.caretColor = .green
        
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
        
        // WICHTIG: TerminalView zum First Responder machen damit Tastatureingaben funktionieren
        DispatchQueue.main.async {
            self.view.window?.makeFirstResponder(terminalView)
        }
    }
    
    override func viewWillDisappear() {
        super.viewWillDisappear()
        // Responder-Kette zurücksetzen wenn das Panel versteckt wird
        self.view.window?.resetCursorRects()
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
    
    // MARK: - Copy-Funktionen
    
    /// Gibt den ausgewählten Text zurück (falls vorhanden)
    func getSelectedText() -> String? {
        return terminalView.selectedText()
    }
    
    /// Gibt den gesamten Terminal-Buffer zurück
    func getTerminalBuffer() -> String? {
        guard let terminalView = terminalView else { return nil }
        
        // Extrahiere den Terminal-Buffer von SwiftTerm
        // SwiftTerm speichert die终端 contents intern
        var buffer = ""
        
        // Die Terminal-View hat Zugriff auf den Scrollback-Buffer
        if let scrollback = terminalView.terminal?.scrollback {
            for line in scrollback {
                buffer += line + "\n"
            }
        }
        
        // Füge auch die aktuellen Zeilen hinzu
        if let screen = terminalView.terminal?.screen {
            for line in screen {
                buffer += line + "\n"
            }
        }
        
        return buffer.isEmpty ? nil : buffer
    }
}
