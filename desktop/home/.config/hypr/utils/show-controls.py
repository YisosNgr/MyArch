#!/usr/bin/env python3
"""Show the Hyprland shortcuts in a floating Catppuccin reference window."""

import json
from pathlib import Path
import subprocess

from PySide6.QtCore import Qt
from PySide6.QtGui import QKeySequence, QShortcut
from PySide6.QtWidgets import (
    QApplication, QFrame, QHBoxLayout, QLabel, QPushButton, QScrollArea,
    QStackedWidget, QVBoxLayout, QWidget,
)


TITLE = "Controles del escritorio"
CONFIG = Path(__file__).resolve().parents[1]
KEY_NAMES = {
    "SUPER": "Win", "CTRL": "Ctrl", "SHIFT": "Shift", "ALT": "Alt",
    "LEFT": "←", "RIGHT": "→", "UP": "↑", "DOWN": "↓", "RETURN": "Intro",
    "ESCAPE": "Esc", "DELETE": "Supr", "BACKSPACE": "Retroceso", "SPACE": "Espacio", "TAB": "Tab",
    "PRIOR": "Re Pág", "COMMA": ",", "PERIOD": ".", "BACKSLASH": "\\",
    "PLUS": "+", "MINUS": "−", "EQUAL": "=", "MOUSE:272": "Clic izq.",
    "MOUSE:273": "Clic der.",
}

# Each row contains an action and one or more chords. Configured chords start
# with kb and can specify a final key or a mouse fallback.
PAGES = (
    ("Ventanas", "Mover, redimensionar y cambiar el estado de una ventana", (
        (("Movimiento y tamaño", (
            ("Arrastrar ventana", "kbMoveWindow", "SUPER + mouse:272"),
            ("Arrastrar en vertical", "kbMoveWindowVertical"),
            ("Mover con el teclado", "SUPER + SHIFT + Flechas"),
            ("Aumentar ancho", "kbWindowIncreaseWidth"),
            ("Reducir ancho", "kbWindowDecreaseWidth"),
            ("Aumentar altura", "kbWindowIncreaseHeight"),
            ("Reducir altura", "kbWindowDecreaseHeight"),
            ("Redimensionar con el ratón", "kbResizeWindow", "SUPER + mouse:273"),
            ("Centrar ventana †", "kbCenterWindow"),
            ("Ajustar tamaño y centrar †", "kbNormalizeWindow"),
        )),),
        (("Estado y foco", (
            ("Minimizar bajo el cursor", "kbMinimizeWindow"),
            ("Recuperar la última minimizada", "kbRestoreMinimizedWindow"),
            ("Alternar flotante y mosaico", "kbToggleWindowFloating"),
            ("Cerrar ventana", "kbCloseWindow"),
            ("Pantalla completa", "kbWindowFullscreen"),
            ("Maximizar con bordes", "kbWindowBorderedFullscreen"),
            ("Modo imagen en imagen", "kbWindowPip"),
            ("Fijar o desfijar", "kbPinWindow"),
            ("Cambiar foco por dirección", "SUPER + ALT + Flechas"),
            ("Siguiente ventana", "kbWindowCycleNext"),
            ("Ventana anterior", "kbWindowCyclePrev"),
        )),),
    ), "† Comparte combinación con un atajo de escritorios."),
    ("Espacios y grupos", "Escritorios, monitores, grupos de ventanas y gestos", (
        (("Navegar y mover", (
            ("Escritorio anterior o siguiente del monitor", "kbPrevWsOnMonitor", "kbNextWsOnMonitor"),
            ("Monitor anterior o siguiente", "kbPrevMonitor", "kbNextMonitor"),
            ("Espacio anterior o siguiente", "kbPrevWs", "kbNextWs"),
            ("Grupo anterior o siguiente ±10 †", "kbPrevWsGroup", "kbNextWsGroup"),
            ("Mover ventana al espacio anterior o siguiente †", "kbMoveWinToWsPrev", "kbMoveWinToWsNext"),
            ("Enviar al espacio especial", "kbMoveWinToWsSpecial"),
            ("Sacar del espacio especial", "kbMoveWinFromWsSpecial"),
        )), ("Espacios especiales", (
            ("Mostrar u ocultar espacio especial", "kbSpecialWs"),
            ("Monitor del sistema · btop", "kbSystemMonitorWs"),
            ("Espacio de música", "kbMusicWs"),
            ("Espacio de comunicación", "kbCommunicationWs"),
            ("Espacio de tareas", "kbTodoWs"),
        ))),
        (("Selección por número", (
            ("Ir a un espacio del grupo actual", "kbGoToWs + 1–9 / 0"),
            ("Mover ventana dentro del grupo †", "kbMoveWinToWs + 1–9 / 0"),
            ("Ir a otro grupo †", "kbGoToWsGroup + 1–9 / 0"),
            ("Mover ventana a otro grupo †", "kbMoveWinToWsGroup + 1–9 / 0"),
        )), ("Grupos de ventanas", (
            ("Siguiente ventana del grupo", "kbWindowGroupCycleNext"),
            ("Ventana anterior del grupo", "kbWindowGroupCyclePrev"),
            ("Crear o alternar agrupación", "kbToggleGroup"),
            ("Sacar ventana del grupo", "kbUngroup"),
            ("Bloquear o desbloquear grupo", "kbGroupLockActive"),
        )), ("Gestos del panel táctil", (
            ("Cambiar de escritorio", "{workspaceSwipeFingers} dedos + Horizontal"),
            ("Alternar espacio especial", "{gestureFingers} dedos + ↑"),
            ("Mostrar u ocultar espacio especial", "{gestureFingers} dedos + ↓"),
            ("Aviso de suspensión desactivada", "{gestureFingersMore} dedos + ↓"),
        ))),
    ), "† Hay combinaciones compartidas. En la selección por número, 0 ocupa la posición 10."),
    ("Aplicaciones", "Lanzar aplicaciones, capturar y grabar la pantalla", (
        (("Abrir aplicaciones", (
            ("Lanzador de aplicaciones", "kbLauncher"),
            ("Terminal · Foot", "kbTerminal"),
            ("Abrir una ventana nueva de Zen", "kbBrowser"),
            ("Obsidian", "kbObsidian"),
            ("Discord", "kbDiscord"),
            ("Spotify", "kbSpotify"),
            ("ChatGPT", "kbChatGPT"),
            ("LifeOS en una ventana de Zen", "kbLifeOS"),
            ("Editor · VSCodium", "kbEditor"),
            ("Archivos · Thunar", "kbFileExplorer"),
            ("Ajustes de audio", "kbAudioSettings"),
        )),),
        (("Captura y grabación", (
            ("Captura con Flameshot", "kbScreenshot"),
            ("Captura con pantalla congelada", "kbScreenshotFreeze"),
            ("Captura de región · Caelestia", "kbScreenshotRegion"),
            ("Grabar pantalla", "kbRecord"),
            ("Grabar con sonido", "kbRecordSound"),
            ("Grabar una región", "kbRecordRegion"),
            ("Copiar color del puntero", "kbColorPicker"),
        )), ("Portapapeles y emojis", (
            ("Abrir historial", "kbClipboard"),
            ("Eliminar entradas del historial", "kbClipboardDel"),
            ("Pegar el elemento más reciente", "kbClipboardPasteLatest"),
            ("Selector de emojis", "kbEmoji"),
        ))),
    ), ""),
    ("Sistema y audio", "Reproducción, brillo, volumen y controles de sesión", (
        (("Multimedia y brillo", (
            ("Subir brillo", "Brillo ↑"),
            ("Bajar brillo", "Brillo ↓"),
            ("Reproducir o pausar", "kbMediaToggle", "Play/Pausa"),
            ("Pista siguiente", "kbMediaNext", "Siguiente"),
            ("Pista anterior", "kbMediaPrev", "Anterior"),
            ("Detener reproducción", "kbMediaStop", "Stop"),
            ("Silenciar o activar audio", "kbVolumeMute", "Mute"),
            ("Silenciar o activar micrófono", "Mute mic."),
            ("Subir volumen", "Vol ↑"),
            ("Bajar volumen", "Vol ↓"),
        )),),
        (("Sesión y escritorio", (
            ("Menú de sesión", "kbSession"),
            ("Barra lateral de Caelestia", "kbShowSidebar"),
            ("Borrar notificaciones", "kbClearNotifs"),
            ("Mostrar u ocultar paneles", "kbShowPanels"),
            ("Bloquear pantalla", "kbLock"),
            ("Arrancar Caelestia y bloquear", "kbRestoreLock"),
            ("Cerrar Caelestia", "SUPER + CTRL + SHIFT + R"),
            ("Reiniciar Caelestia", "SUPER + CTRL + ALT + R"),
            ("Aviso de suspensión desactivada", "kbSleep"),
            ("Enviar notificación de prueba", "SUPER + ALT + F12"),
            ("Mostrar esta guía", "kbShowControls"),
        )),),
    ), ""),
)

# desktop-engine-controller:begin
def controller_reference_page():
    command = Path.home() / ".local/bin/desktop-engine-controller"
    try:
        page = subprocess.check_output(
            [command, "reference"], text=True, timeout=1.5, stderr=subprocess.DEVNULL,
        )
        return json.loads(page)
    except (OSError, ValueError, subprocess.SubprocessError):
        return (
            "Mando Xbox", "Guía de controles del mando", [],
            "No se pudieron leer las asignaciones. Revisa el Centro del mando en Nexus → Desktop.",
        )


PAGES += (controller_reference_page(),)
# desktop-engine-controller:end

STYLE = """
QWidget { color: #cdd6f4; font-family: "Adwaita Sans", sans-serif; font-size: 13px; }
#controls, #contentBody, QScrollArea { background: #11111b; border: 0; }
#sidebar { background: #181825; border-right: 1px solid #313244; border-top: 2px solid #cba6f7; }
#section { background: #1e1e2e; border: 1px solid #313244; border-radius: 12px; }
#title { font-size: 31px; font-weight: 850; }
#brand { font-size: 25px; font-weight: 850; }
#eyebrow, #sectionTitle { color: #cba6f7; font-weight: 700; font-size: 11px; }
#subtitle { color: #bac2de; }
#hint { color: #a6adc8; font-size: 12px; }
#separator { background: #313244; max-height: 1px; min-height: 1px; }
#key, #eyebrow, #sectionTitle { font-family: "JetBrainsMono Nerd Font", monospace; }
#key { background: #313244; border: 1px solid #45475a; border-radius: 4px; padding: 2px 6px; font-size: 11px; font-weight: 700; }
#key[last="true"] { color: #cba6f7; }
QPushButton { background: transparent; border: 1px solid transparent; border-radius: 6px; padding: 7px 10px; text-align: left; }
QPushButton:hover, QPushButton:checked { background: #313244; color: #e6e9ff; }
QPushButton:checked { border-left: 2px solid #cba6f7; }
QPushButton:focus { border-color: #b4befe; }
#close { background: #1e1e2e; border: 1px solid #45475a; font-size: 17px; padding: 3px 9px; }
#close:hover { background: #313244; }
QScrollBar:vertical { width: 7px; background: transparent; margin: 0; }
QScrollBar::handle:vertical { background: #585b70; border-radius: 3px; min-height: 25px; }
QScrollBar::add-line:vertical, QScrollBar::sub-line:vertical { height: 0; }
"""


def load_vars():
    code = """
    local vars = require("variables")
    local values = {}
    for key, value in pairs(vars) do
        if key:match("^kb") or key:match("Fingers") then values[key] = value end
    end
    print(require("utils.json").encode(values))
    """
    return json.loads(subprocess.check_output(
        ["lua", "-e", code], cwd=CONFIG, text=True, timeout=3,
    ))


def chords(specs, values):
    seen = set()
    for spec in specs:
        name, _, suffix = spec.partition(" + ")
        if name.startswith("kb"):
            shortcut = values.get(name, "")
            if not shortcut:
                continue
            spec = f"{shortcut} + {suffix}" if suffix else shortcut
        keys = [KEY_NAMES.get(key.upper(), key) for key in spec.format_map(values).split(" + ")]
        if tuple(keys) not in seen:
            seen.add(tuple(keys))
            yield keys


def label(text, style="", wrap=False):
    widget = QLabel(text)
    widget.setTextFormat(Qt.TextFormat.PlainText)
    widget.setObjectName(style)
    widget.setWordWrap(wrap)
    return widget


def line():
    frame = QFrame()
    frame.setObjectName("separator")
    return frame


from desktop_engine_shortcut_art import ART_STYLE, ShortcutPreview, ShortcutRow


STYLE += ART_STYLE


def shortcut_card(title, rows, values):
    card = QFrame()
    card.setObjectName("section")
    layout = QVBoxLayout(card)
    layout.setContentsMargins(15, 11, 15, 11)
    layout.setSpacing(6)
    layout.addWidget(label("▮ " + title.upper(), "sectionTitle"))
    for action, *specs in rows:
        alternatives = list(chords(specs, values))
        if not alternatives:
            continue
        layout.addWidget(line())
        row = QHBoxLayout()
        row.setSpacing(3)
        preview_row = ShortcutRow(row, action, alternatives)
        row.addWidget(label(action, wrap=True), 1)
        key_list = QVBoxLayout()
        key_list.setSpacing(3)
        for keys in alternatives:
            key_row = QHBoxLayout()
            key_row.setSpacing(3)
            key_row.addStretch()
            for index, key in enumerate(keys):
                cap = label(key, "key")
                cap.setProperty("last", index == len(keys) - 1)
                key_row.addWidget(cap)
            key_list.addLayout(key_row)
        row.addLayout(key_list)
        layout.addWidget(preview_row)
    return card


def content_page(sections, note, values):
    scroll = QScrollArea()
    scroll.setWidgetResizable(True)
    scroll.setHorizontalScrollBarPolicy(Qt.ScrollBarPolicy.ScrollBarAlwaysOff)
    body = QWidget()
    body.setObjectName("contentBody")
    page = QVBoxLayout(body)
    page.setContentsMargins(0, 0, 7, 0)
    columns = QHBoxLayout()
    columns.setSpacing(12)
    for sections_in_column in sections:
        column = QVBoxLayout()
        column.setSpacing(12)
        for heading, rows in sections_in_column:
            column.addWidget(shortcut_card(heading, rows, values))
        column.addStretch()
        columns.addLayout(column, 1)
    page.addLayout(columns)
    if note:
        page.addWidget(label(note, "hint", wrap=True))
    page.addStretch()
    scroll.setWidget(body)
    return scroll


class Controls(QWidget):
    def __init__(self, values):
        super().__init__(None, Qt.WindowType.FramelessWindowHint)
        self.setWindowTitle(TITLE)
        self.setObjectName("controls")
        self.setMinimumSize(820, 530)
        root = QHBoxLayout(self)
        root.setContentsMargins(0, 0, 0, 0)
        root.setSpacing(0)

        sidebar = QFrame()
        sidebar.setObjectName("sidebar")
        sidebar.setFixedWidth(163)
        nav = QVBoxLayout(sidebar)
        nav.setContentsMargins(13, 24, 13, 18)
        nav.setSpacing(9)
        nav.addWidget(label("ATAJOS", "brand"))
        nav.addWidget(label("HYPRLAND", "eyebrow"))
        nav.addSpacing(9)
        nav.addWidget(line())
        root.addWidget(sidebar)

        main = QVBoxLayout()
        main.setContentsMargins(25, 21, 20, 16)
        main.setSpacing(10)
        root.addLayout(main, 1)
        header = QHBoxLayout()
        header.addWidget(label(TITLE.upper(), "eyebrow"), 1)
        close = QPushButton("×")
        close.setObjectName("close")
        close.setAccessibleName("Cerrar guía")
        close.setToolTip("Cerrar (Esc)")
        close.clicked.connect(self.close)
        header.addWidget(close)
        main.addLayout(header)
        self.heading = label("", "title")
        self.subtitle = label("", "subtitle")
        main.addWidget(self.heading)
        main.addWidget(self.subtitle)
        main.addWidget(line())
        self.pages = QStackedWidget()
        main.addWidget(self.pages, 1)
        self.buttons = []

        for index, (title, _, sections, note) in enumerate(PAGES):
            button = QPushButton(title)
            button.setCheckable(True)
            button.clicked.connect(lambda checked, index=index: self.select_page(index))
            self.buttons.append(button)
            nav.addWidget(button)
            self.pages.addWidget(content_page(sections, note, values))

        nav.addStretch()
        nav.addWidget(label("Win = Super\nShift = Mayús", "hint"))
        main.addWidget(line())
        footer = QHBoxLayout()
        footer.addWidget(label("Arch Linux · Hyprland", "hint"), 1)
        footer.addWidget(label("Esc para cerrar", "hint"))
        main.addLayout(footer)
        escape = QShortcut(QKeySequence("Esc"), self)
        escape.activated.connect(self.close)
        self.preview = ShortcutPreview(self.pages)
        main.insertWidget(main.indexOf(self.pages), self.preview)
        self.select_page(0)

    def select_page(self, index):
        title, subtitle, _, _ = PAGES[index]
        self.heading.setText(title.upper())
        self.subtitle.setText(subtitle)
        self.pages.setCurrentIndex(index)
        self.preview.choose_page(index, title)
        for position, button in enumerate(self.buttons):
            button.setChecked(position == index)


if __name__ == "__main__":
    app = QApplication([])
    app.setApplicationName("hyprland-controls")
    app.setDesktopFileName("hyprland-controls")
    app.setStyle("Fusion")
    app.setStyleSheet(STYLE)
    controls = Controls(load_vars())
    controls.show()
    raise SystemExit(app.exec())
