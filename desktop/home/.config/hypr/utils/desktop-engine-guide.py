#!/usr/bin/env python3
"""Native version guides for the Hyprland function keys."""
import argparse
import json
from pathlib import Path

from PySide6.QtCore import Qt
from PySide6.QtGui import QKeySequence, QShortcut
from PySide6.QtWidgets import (QApplication, QFrame, QHBoxLayout, QLabel, QPushButton,
                               QScrollArea, QStackedWidget, QVBoxLayout, QWidget)

HERE = Path(__file__).resolve().parent


def label(text, name="", wrap=False):
    item = QLabel(text)
    item.setTextFormat(Qt.TextFormat.PlainText)
    item.setWordWrap(wrap)
    item.setObjectName(name)
    return item


def separator():
    widget = QFrame()
    widget.setObjectName("separator")
    return widget


def card(heading, rows):
    frame = QFrame()
    frame.setObjectName("section")
    layout = QVBoxLayout(frame)
    layout.setContentsMargins(15, 11, 15, 11)
    layout.setSpacing(7)
    layout.addWidget(label("▮ " + heading, "sectionTitle", True))
    for title, text in rows:
        layout.addWidget(separator())
        title_widget = label(title, wrap=True)
        font = title_widget.font()
        font.setBold(True)
        title_widget.setFont(font)
        layout.addWidget(title_widget)
        layout.addWidget(label(text, "subtitle", True))
    return frame


def page_view(page):
    scroll = QScrollArea()
    scroll.setWidgetResizable(True)
    scroll.setHorizontalScrollBarPolicy(Qt.ScrollBarPolicy.ScrollBarAlwaysOff)
    body = QWidget()
    body.setObjectName("contentBody")
    stack = QVBoxLayout(body)
    stack.setContentsMargins(0, 0, 7, 0)
    columns = QHBoxLayout()
    columns.setSpacing(12)
    for section in page["sections"]:
        columns.addWidget(card(section["heading"], section["rows"]), 1, Qt.AlignmentFlag.AlignTop)
    stack.addLayout(columns)
    heading, example = page["example"]
    stack.addWidget(label(heading, "eyebrow", True))
    stack.addWidget(label(example, "subtitle", True))
    stack.addStretch()
    scroll.setWidget(body)
    return scroll


class Guide(QWidget):
    def __init__(self, number, book):
        super().__init__(None, Qt.WindowType.FramelessWindowHint)
        title = f"Desktop Engine V{number}"
        self.setWindowTitle(title)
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
        nav.addWidget(label("ENGINE", "brand"))
        nav.addWidget(label(book["tag"], "eyebrow"))
        nav.addWidget(separator())
        root.addWidget(sidebar)
        main = QVBoxLayout()
        main.setContentsMargins(25, 21, 20, 16)
        main.setSpacing(10)
        root.addLayout(main, 1)
        header = QHBoxLayout()
        header.addWidget(label(title.upper(), "eyebrow"), 1)
        close = QPushButton("×")
        close.setObjectName("close")
        close.setAccessibleName("Cerrar guía")
        close.setToolTip("Cerrar (Esc)")
        close.clicked.connect(self.close)
        header.addWidget(close)
        main.addLayout(header)
        heading, subtitle = label("", "title", True), label("", "subtitle", True)
        main.addWidget(heading)
        main.addWidget(subtitle)
        main.addWidget(separator())
        stack = QStackedWidget()
        main.addWidget(stack, 1)
        buttons = []
        def select(index):
            page = book["pages"][index]
            heading.setText(page["title"])
            subtitle.setText(page["description"])
            stack.setCurrentIndex(index)
            for i, button in enumerate(buttons):
                button.setChecked(i == index)
        for index, page in enumerate(book["pages"]):
            button = QPushButton(page["nav"])
            button.setCheckable(True)
            button.clicked.connect(lambda checked=False, i=index: select(i))
            nav.addWidget(button)
            buttons.append(button)
            stack.addWidget(page_view(page))
        nav.addStretch()
        nav.addWidget(label(book["key"] + " · Abrir / cerrar", "hint"))
        main.addWidget(separator())
        footer = QHBoxLayout()
        footer.addWidget(label("Arch Linux · Hyprland", "hint"), 1)
        footer.addWidget(label("Esc para cerrar", "hint"))
        main.addLayout(footer)
        self.escape = QShortcut(QKeySequence("Esc"), self)
        self.escape.activated.connect(self.close)
        select(0)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("version", choices=("1", "2", "3"))
    number = parser.parse_args().version
    books = json.loads((HERE / "desktop-engine-guides.json").read_text())
    app = QApplication([])
    app.setApplicationName("desktop-engine-guide-v" + number)
    app.setDesktopFileName(app.applicationName())
    app.setStyle("Fusion")
    app.setStyleSheet((HERE / "desktop-engine-guide.qss").read_text())
    guide = Guide(number, books[number])
    guide.show()
    raise SystemExit(app.exec())
