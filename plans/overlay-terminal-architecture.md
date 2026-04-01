# Overlay Terminal - Architektur-Empfehlung

## 1. Technologie-Stack Empfehlung

| Komponente | Empfehlung | Begründung |
|------------|------------|------------|
| **Sprache/Framework** | **Swift + AppKit** | Native Performance, voller Zugriff auf macOS APIs, kein Electron-Overhead |
| **Global Hotkey** | **HotKey** (soffes/HotKey) | Einfachste Swift-Lösung, wrappt Carbon APIs, aktiv gepflegt |
| **Terminal-Emulator** | **SwiftTerm** (migueldeicaza/SwiftTerm) | Bietet `LocalProcessTerminalView` für PTY + Shell-Integration |
| **Fenster-Typ** | **NSPanel (floating)** | Speziell für overlay-artige Fenster, kann über anderen Fenstern bleiben |

---

## 2. Antworten auf die Fragen

### 2.1 Technologie-Stack
**Swift/native** ist die beste Wahl wegen:
- Kein Electron-Ballast (speicher-effizient)
- Volle Kontrolle über Fenster-Verhalten
- SwiftTerm bietet Out-of-the-Box PTY-Unterstützung
- Carbon-basierte HotKey-Bibliothek funktioniert zuverlässig

### 2.2 Terminal-Umsetzung
**SwiftTerm mit `LocalProcessTerminalView`**:
- PTY wird automatisch verwaltet
- Verbindet Terminal-UI mit einer laufenden Shell (/bin/zsh oder /bin/bash)
- Unterstützt ANSI-Escape-Sequenzen, Unicode, etc.
- Bereits in kommerziellen Apps im Einsatz (Secure Shellfish, La Terminal)

Alternativ: **Eigenes PTY mit Kaiede/PtyKit** - aber mehr Aufwand.

### 2.3 Globaler Hotkey
**HotKey-Paket** mit folgender Konfiguration:
```swift
let hotKey = HotKey(key: .space, modifiers: [.option], keyDownHandler: { [weak self] in
    self?.toggleTerminal()
})
```

Für die **Akzent-Taste (´/\`)** muss der Carbon Keycode verwendet werden:
- Akzent-Taste (nicht-ASCII): `kVK_Space` oder spezieller Code
- Option (⌥): `.option` Modifier

### 2.4 Fenster-Dekoration
**Randlos (Borderless) mit benutzerdefinierter Titelleiste**:
- Keine system-eigene Titelleiste = volle Kontrolle über das Design
- Eigenes Drag-Rechteck für Fensterbewegung
- Optionale Schließen-Schaltfläche (⌘+W kann trotzdem funktionieren)

### 2.5 Terminal.app oder eigenes Terminal
**Eigenes Terminal (SwiftTerm)** weil:
- Terminal.app kann nicht als eingebettete Ansicht verwendet werden
- Nur als separate Anwendung mit `NSWorkspace` starten (nicht gewünscht)
- SwiftTerm bietet dieselbe Funktionalität mit voller Kontrolle

---

## 3. System-Architektur

```mermaid
graph TB
    subgraph "App Lifecycle"
        A[App Launch] --> B[LSUIElement App<br/>Kein Dock-Icon]
        B --> C[StatusBar Item<br/>Optionale Konfiguration]
    end
    
    subgraph "Hotkey Registration"
        D[HotKey.register<br/>⌥ + Akzent] --> E[Global Event Tap]
        E --> F[KeyDown Event]
    end
    
    subgraph "Window Management"
        F --> G[toggleTerminal]
        G -->|Show| H[NSPanel. makeKeyAndOrderFront]
        G -->|Hide| I[NSPanel.orderOut]
    end
    
    subgraph "Terminal Component"
        J[SwiftTerm TerminalView] --> K[LocalProcessTerminalView]
        K --> L[PTY Master/Slave]
        L --> M[Shell /bin/zsh]
    end
    
    H --> J
    J --> K
```

---

## 4. Fenster-Konfiguration

### Positionierung
```swift
// Obere Mitte der oberen Bildschirmhälfte
let screenFrame = NSScreen.main?.visibleFrame ?? .zero
let panelWidth: CGFloat = 800
let panelHeight: CGFloat = 400
let xPos = (screenFrame.width - panelWidth) / 2
let yPos = screenFrame.height / 2 + screenFrame.minY - panelHeight

let panel = NSPanel(
    contentRect: NSRect(x: xPos, y: yPos, width: panelWidth, height: panelHeight),
    styleMask: [.borderless, .nonactivatingPanel, .hudWindow],
    backing: .buffered,
    defer: false
)
```

### Fenster-Attribute
- **alwaysOnTop**: `true` (NSWindow.Level.floating)
- **hideOnDeactivate**: `false`
- **becomesKeyOnlyIfMouseClick**: `true`
- **styleMask**: `.borderless`

---

## 5. Todo-Liste für Implementierung

- [ ] **Projekt setup**: macOS App ohne Storyboard (SwiftUI oder AppKit)
- [ ] **LSUIElement konfigurieren**: Info.plist - kein Dock-Icon
- [ ] **HotKey installieren**: via SPM/Package.swift
- [ ] **SwiftTerm integrieren**: Terminal-Emulator Bibliothek
- [ ] **NSPanel erstellen**: Floating Panel für Overlay
- [ ] **Positionierung implementieren**: Oben Mitte, obere Bildschirmhälfte
- [ ] **Terminal-View einbetten**: LocalProcessTerminalView mit Shell
- [ ] **Toggle-Logik**: Hotkey → Panel show/hide
- [ ] **Tastenkombination konfigurieren**: ⌥ + Akzent-Taste
- [ ] **Test und Verifizierung**

---

## 6. Abhängigkeiten (Swift Package Manager)

```swift
// Package.swift oder via Xcode SPM
dependencies: [
    .package(url: "https://github.com/soffes/HotKey", from: "0.2.0"),
    .package(url: "https://github.com/migueldeicaza/SwiftTerm", from: "1.0.0")
]
```

---

## 7. Wichtige Hinweise

### Accessibility-Berechtigung
Für globale Hotkeys benötigt die App **Input Monitoring** Berechtigung in:
- System Settings → Privacy & Security → Input Monitoring

### LSUIElement
Für ein echtes Overlay ohne Dock-Icon:
```xml
<key>LSUIElement</key>
<true/>
```

### Shell-Auswahl
Standard-Shell des Benutzers ermitteln:
```swift
let shell = FileManager.default.string(withFileContentType: .shellScript, atPath: NSHomeDirectory() + "/.zshrc")
// Oder Process.run mit $SHELL
```

---

## 8. Alternative Ansätze (Übersicht)

| Ansatz | Vorteile | Nachteile |
|--------|----------|-----------|
| **Swift + SwiftTerm** (empfohlen) | Nativ, performant, volle Kontrolle | Mehr Eigenentwicklung |
| **Electron + xterm.js** | Cross-Platform, vertraute Web-Technologien | Schwergewichtig, RAM-intensiv |
| **Python + pyte** | Schnelle Prototyp-Entwicklung | GIL, weniger native Integration |
| **Terminal.app einbetten** | Kein eigener Emulator | Nicht möglich - nur extern starten |
