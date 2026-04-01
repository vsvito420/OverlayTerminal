# Overlay-Terminal

Ein schwebendes Terminal für macOS – schnell, transparent und immer griffbereit.

![macOS](https://img.shields.io/badge/macOS-12%2B-blue)
![Swift](https://img.shields.io/badge/Swift-5.9-orange)
![License](https://img.shields.io/badge/License-MIT-green)

## Übersicht

Overlay-Terminal ist ein natives macOS-Programm, das ein schwebendes Terminal-Fenster bereitstellt, das sich mit einer globalen Tastenkombination ein- und ausblenden lässt. Es kombiniert die Leistung einer normalen ZSH-Shell mit einer eleganten, halbtransparenten HUD-Oberfläche.

## Features

### Kernfunktionen

- **Globaler Hotkey**: Toggle mit `Option + Akzent-Taste` (´/\`)
- **Schwebende Position**: Oben in der Mitte der oberen Bildschirmhälfte
- **Transparentes Floating Panel**: Moderne, schwebende Fensterdarstellung
- **Vibrancy-Effekt**: Native macOS HUD-Optik mit Blur-Effekt
- **Vollständige Shell-Unterstützung**: Normale ZSH-Shell mit korrektem PATH

### Copy-Buttons

- **Copy**: Kopiert die aktuelle Auswahl
- **Copy All**: Kopiert den gesamten Terminal-Inhalt
- **Paste**: Fügt Text aus der Zwischenablage ein

### Tastenkombinationen

| Aktion | Tastenkombination |
|--------|-------------------|
| Kopieren | `Cmd + C` |
| Einfügen | `Cmd + V` |
| Alles kopieren | `Cmd + Shift + C` |

### Systemintegration

- **Menu Bar Tray Icon**: Schneller Zugriff auf Einstellungen
- **Einstellbare Hotkeys**: Hotkey-Konfiguration über Settings änderbar
- **Custom App Icon**: Optisch ansprechendes Anwendungssymbol

## Technologie-Stack

| Komponente | Technologie |
|------------|-------------|
| Sprache | Swift + AppKit |
| Terminal-Emulator | SwiftTerm |
| Globale Hotkeys | HotKey (soffes/HotKey) |
| Projekt-Generator | XcodeGen |
| UI-Framework | AppKit (nativ) |

## Projektstruktur

```
overlay-terminal/
├── project.yml                  # XcodeGen Konfiguration
├── OverlayTerminal.xcodeproj/   # Xcode Projekt
├── Resources/
│   └── AppIcon.appiconset/      # App Icon Assets
└── Sources/
    ├── main.swift               # App Entry Point
    ├── AppDelegate.swift        # Applikations-Delegat
    ├── TerminalPanel.swift      # Floating Panel Implementierung
    ├── TerminalViewController.swift  # Terminal View Logik
    ├── HotkeyManager.swift      # Globale Hotkey-Verwaltung
    ├── SettingsWindowController.swift  # Einstellungen-Fenster
    ├── HotkeyConfigurationView.swift   # Hotkey-Konfiguration UI
    └── Info.plist               # App Metadaten
```

## Systemanforderungen

- **macOS**: Version 12.0 (Monterey) oder höher
- **Xcode**: Version 15.0 oder höher (für Build)
- **XcodeGen**: Für die Projektgenerierung

## Installation & Build

### 1. XcodeGen installieren

Falls noch nicht vorhanden:

```bash
brew install xcodegen
```

### 2. Projekt generieren

```bash
cd overlay-terminal
xcodegen generate
```

### 3. Projekt bauen

```bash
xcodebuild -project OverlayTerminal.xcodeproj -scheme OverlayTerminal -configuration Debug build
```

### 4. App ausführen

Die kompilierte App befindet sich im DerivedData-Ordner:

```bash
open ~/Library/Developer/Xcode/DerivedData/OverlayTerminal-*/Build/Products/Debug/OverlayTerminal.app
```

## Erste Schritte

1. **App starten**: OverlayTerminal.app ausführen
2. **Berechtigung erteilen**: Unter **Systemeinstellungen > Datenschutz & Sicherheit > Input Monitoring** die Berechtigung für OverlayTerminal erteilen
3. **Terminal toggeln**: `Option + Akzent-Taste` (´/\`) drücken
4. **Settings öffnen**: Auf das Menu Bar Icon klicken für Hotkey-Konfiguration

## Konfiguration

### Hotkey ändern

1. Auf das Menu Bar Tray Icon klicken
2. "Einstellungen" oder "Settings" auswählen
3. Gewünschte Tastenkombination konfigurieren
4. Änderungen werden automatisch gespeichert

## Abhängigkeiten

Das Projekt nutzt Swift Package Manager (SPM) mit folgenden Paketen:

- **SwiftTerm**: Professioneller Terminal-Emulator für Swift
- **HotKey**: Einfache globale Hotkey-Verwaltung für macOS

Alle Abhängigkeiten werden automatisch via SPM aufgelöst.

## Lizenz

Dieses Projekt ist unter der **MIT-Lizenz** veröffentlicht. Weitere Informationen finden Sie in der [`LICENSE`](LICENSE) Datei.

## Mitwirken

Kontributionen sind willkommen! Bitte erstellen Sie einen Fork und reichen Sie Pull-Requests ein.

---

Entwickelt mit ❤️ für macOS-Nutzer
