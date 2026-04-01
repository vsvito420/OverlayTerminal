import AppKit
import SwiftTerm

class TerminalViewController: NSViewController, LocalProcessTerminalViewDelegate {
    
    private var terminalView: LocalProcessTerminalView!
    
    override func loadView() {
        // Terminal View mit Frame erstellen
        terminalView = LocalProcessTerminalView(frame: NSRect(x: 0, y: 0, width: 800, height: 400))
        self.view = terminalView
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        configureTerminal()
    }
    
    private func configureTerminal() {
        // Delegate setzen
        terminalView.processDelegate = self
        
        // Automatisches Resizing
        terminalView.autoresizingMask = [.width, .height]
        
        // Farben konfigurieren
        terminalView.nativeForegroundColor = .white
        terminalView.nativeBackgroundColor = .black
        terminalView.caretColor = .green
        
        // Option als Meta-Key für ESC
        terminalView.optionAsMetaKey = true
    }
    
    override func viewDidAppear() {
        super.viewDidAppear()
        // Shell-Prozess starten
        terminalView.startProcess()
        
        // WICHTIG: TerminalView zum First Responder machen damit Tastatureingaben funktionieren
        // Das Panel ist non-activating, daher müssen wir explizit den Focus setzen
        DispatchQueue.main.async {
            self.view.window?.makeFirstResponder(self.terminalView)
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
}
