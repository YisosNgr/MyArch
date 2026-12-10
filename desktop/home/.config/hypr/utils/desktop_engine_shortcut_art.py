"""Interactive device drawings for Hyprland's F10 shortcut guide."""
from PySide6.QtCore import QEasingCurve, QPointF, QRectF, Qt, QVariantAnimation, Signal
from PySide6.QtGui import QColor, QFont, QPainter, QPainterPath, QPen
from PySide6.QtWidgets import QFrame, QHBoxLayout, QLabel, QPushButton, QVBoxLayout, QWidget


SURFACE = QColor('#1e1e2e')
INSET = QColor('#181825')
KEY = QColor('#313244')
BORDER = QColor('#585b70')
FOREGROUND = QColor('#cdd6f4')
MUTED = QColor('#a6adc8')
ACCENT = QColor('#cba6f7')

KEY_ROWS = (
    ('Esc', 'F1', 'F2', 'F3', 'F4', 'F5', 'F6', 'F7', 'F8', 'F9', 'F10', 'F11', 'F12'),
    tuple('1234567890') + ('−', '=', 'Retroceso'),
    ('Tab', *'QWERTYUIOP', '+', 'Intro'),
    ('Bloq', *'ASDFGHJKL', 'Ñ', 'Ç'),
    ('Shift', *'ZXCVBNM', ',', '.', '↑', 'Supr'),
    ('Ctrl', 'Win', 'Alt', 'Espacio', '←', '↓', '→'),
)
WIDE_KEYS = {'Esc': 1.33, 'Retroceso': 1.7, 'Tab': 1.4, 'Intro': 1.65,
             'Bloq': 1.6, 'Shift': 1.8, 'Ctrl': 1.4, 'Win': 1.35, 'Alt': 1.35, 'Espacio': 5.2}
PAD_BUTTONS = {
    'LT': (87, 5, 37, 14), 'RT': (202, 5, 37, 14),
    'LB': (81, 19, 47, 14), 'RB': (198, 19, 47, 14),
    'View': (133, 49, 26, 13), 'Menu': (167, 49, 27, 13),
    'Share': (150, 66, 26, 12), 'Xbox': (151, 26, 24, 16),
}
PAD_FACE = {
    'Y': (218, 46, '#f9e2af'), 'B': (233, 61, '#f38ba8'),
    'A': (218, 76, '#a6e3a1'), 'X': (203, 61, '#89b4fa'),
}
PAD_DPAD = {'↑': (132, 72), '←': (121, 83), '→': (143, 83), '↓': (132, 94)}
ARROWS = {'↑': (0, -1), '↓': (0, 1), '←': (-1, 0), '→': (1, 0)}


def color_between(start, finish, amount):
    return QColor.fromRgbF(
        start.redF() + (finish.redF() - start.redF()) * amount,
        start.greenF() + (finish.greenF() - start.greenF()) * amount,
        start.blueF() + (finish.blueF() - start.blueF()) * amount,
    )


def device_kind(page, keys):
    if page == 'Mando Xbox':
        return 'Xbox'
    if any('dedos' in key for key in keys):
        return 'Panel táctil'
    if any(key.startswith('Clic ') for key in keys):
        return 'Teclado y ratón' if len(keys) > 1 else 'Ratón'
    return 'Teclado'


class DeviceDrawing(QWidget):
    def __init__(self):
        super().__init__()
        self.setFixedSize(264, 112)
        self.kind = 'Teclado'
        self.keys = ()
        self.level = 1.
        self.animation = QVariantAnimation(self, startValue=.28, endValue=1., duration=180)
        self.animation.setEasingCurve(QEasingCurve.Type.OutCubic)
        self.animation.valueChanged.connect(self.animate)

    def animate(self, value):
        self.level = value
        self.update()

    def display(self, kind, keys):
        self.kind, self.keys = kind, tuple(keys)
        self.animation.stop()
        self.animation.start()

    def capsule(self, painter, box, word='', active=False, radius=4, size=9, ink=FOREGROUND):
        painter.setBrush(color_between(KEY, ACCENT, self.level) if active else KEY)
        painter.setPen(QPen(ACCENT if active else BORDER, .85))
        painter.drawRoundedRect(box, radius, radius)
        if word:
            font = QFont('JetBrainsMono Nerd Font')
            font.setPixelSize(size)
            font.setBold(active)
            painter.setFont(font)
            painter.setPen(INSET if active and self.level > .57 else ink)
            painter.drawText(box, Qt.AlignmentFlag.AlignCenter, word)

    def arrow(self, painter, start, end):
        delta = end - start
        painter.setPen(QPen(ACCENT, 1.8, Qt.PenStyle.SolidLine, Qt.PenCapStyle.RoundCap))
        painter.drawLine(start, end)
        cross = QPointF(-delta.y(), delta.x())
        painter.drawLine(end, end - delta * .26 + cross * .18)
        painter.drawLine(end, end - delta * .26 - cross * .18)

    def paintEvent(self, _event):
        painter = QPainter(self)
        painter.setRenderHint(QPainter.RenderHint.Antialiasing)
        factor = min(self.width() / 326, self.height() / 130)
        painter.translate((self.width() - 326 * factor) / 2, (self.height() - 130 * factor) / 2)
        painter.scale(factor, factor)
        if self.kind == 'Xbox':
            self.gamepad(painter)
        elif self.kind == 'Panel táctil':
            self.touchpad(painter)
        elif 'ratón' in self.kind.casefold():
            self.mouse(painter)
        else:
            self.keyboard(painter)

    def keyboard(self, painter):
        box = QRectF(5, 6, 316, 118)
        painter.setBrush(INSET)
        painter.setPen(QPen(BORDER, 1.1))
        painter.drawRoundedRect(box, 10, 10)
        expanded = set(self.keys)
        if 'Flechas' in expanded:
            expanded.update(ARROWS)
        if '1–9 / 0' in expanded:
            expanded.update('1234567890')
        represented = {key for row in KEY_ROWS for key in row}
        extra = [key for key in self.keys if key not in represented and key not in {'Flechas', '1–9 / 0'}]
        for index, row in enumerate(KEY_ROWS):
            keys = (*row[:max(5, len(row) - len(extra))], *extra) if index == 0 and extra else row
            units = [max(1.7, min(5, len(key) / 2)) if key in extra else WIDE_KEYS.get(key, 1.) for key in keys]
            unit = (297 - (len(keys) - 1) * 2.6) / sum(units)
            x = 14.
            for key, width in zip(keys, units):
                width *= unit
                self.capsule(painter, QRectF(x, 13 + 17.4 * index, width, 14.8), key,
                             key in expanded, radius=2.7, size=7 if len(key) > 3 else 8)
                x += width + 2.6

    def gamepad(self, painter):
        # Front view. The shape occupies the centre of the wider preview
        # canvas, so the buttons and sticks keep their circular geometry.
        path = QPainterPath(QPointF(84, 27))
        path.cubicTo(98, 16, 123, 20, 138, 23)
        path.cubicTo(149, 26, 177, 26, 188, 23)
        path.cubicTo(203, 20, 228, 16, 242, 27)
        path.cubicTo(251, 35, 257, 55, 263, 79)
        path.cubicTo(269, 104, 267, 121, 255, 125)
        path.cubicTo(244, 129, 233, 119, 222, 109)
        path.cubicTo(211, 99, 204, 97, 195, 101)
        path.cubicTo(183, 108, 143, 108, 131, 101)
        path.cubicTo(122, 97, 115, 99, 104, 109)
        path.cubicTo(93, 119, 82, 129, 71, 125)
        path.cubicTo(59, 121, 57, 104, 63, 79)
        path.cubicTo(69, 55, 75, 35, 84, 27)
        path.closeSubpath()
        painter.setBrush(INSET)
        painter.setPen(QPen(MUTED, 1.3))
        painter.drawPath(path)

        for left in (True, False):
            def grip(x, y):
                return QPointF(x if left else 326 - x, y)
            seam = QPainterPath(grip(76, 53))
            seam.cubicTo(grip(75, 71), grip(61, 102), grip(69, 115))
            seam.cubicTo(grip(75, 127), grip(93, 110), grip(103, 101))
            painter.setBrush(Qt.BrushStyle.NoBrush)
            painter.setPen(QPen(BORDER, .8))
            painter.drawPath(seam)

        keys = set(self.keys)
        if 'Cruceta' in keys:
            keys.update(ARROWS)
        for key, box in PAD_BUTTONS.items():
            self.capsule(painter, QRectF(*box), key, key in keys, 4, 8)
        for key, (x, y, color) in PAD_FACE.items():
            self.capsule(painter, QRectF(x - 7.5, y - 7.5, 15, 15), key,
                         key in keys, 7.5, 9.5, QColor(color))
        painter.setBrush(QColor('#11111b'))
        painter.setPen(QPen(BORDER, .9))
        painter.drawEllipse(QRectF(113, 64, 38, 38))
        cross = QPainterPath()
        cross.addRoundedRect(QRectF(126, 67, 12, 32), 3, 3)
        along = QPainterPath()
        along.addRoundedRect(QRectF(116, 77, 32, 12), 3, 3)
        painter.setBrush(KEY)
        painter.drawPath(cross.united(along))
        for key, (x, y) in PAD_DPAD.items():
            self.capsule(painter, QRectF(x - 5, y - 5, 10, 10), key, key in keys, 2.5, 8.5)

        for key, stick, x, y in (('L3', 'Stick izq.', 105, 53), ('R3', 'Stick der.', 187, 87)):
            self.capsule(painter, QRectF(x - 14, y - 14, 28, 28), radius=14)
            active = key in keys or stick in keys
            self.capsule(painter, QRectF(x - 10, y - 10, 20, 20), key, active, 10)
            if stick in keys:
                if key == 'L3':
                    self.arrow(painter, QPointF(95, 63), QPointF(85, 73))
                    self.arrow(painter, QPointF(113, 44), QPointF(125, 35))
                else:
                    self.arrow(painter, QPointF(201, 88), QPointF(214, 88))
                    self.arrow(painter, QPointF(186, 103), QPointF(186, 114))

    def mouse(self, painter):
        origin = 125 if self.kind == 'Ratón' else 204
        body = QRectF(origin, 9, 76, 110)
        painter.setPen(QPen(BORDER, 1.2))
        painter.setBrush(INSET)
        painter.drawRoundedRect(body, 30, 30)
        for index, key in enumerate(('Clic izq.', 'Clic der.')):
            self.capsule(painter, QRectF(origin + 9 + index * 36, 21, 22, 37),
                         'I' if index == 0 else 'D', key in self.keys, 9, 11)
        self.capsule(painter, QRectF(origin + 34, 27, 8, 23), radius=4)
        modifiers = [key for key in self.keys if not key.startswith('Clic ')]
        if modifiers:
            for index, key in enumerate(modifiers):
                self.capsule(painter, QRectF(14 + index * 57, 48, 50, 30), key, True, 6, 11)
            painter.setPen(MUTED)
            painter.drawText(QRectF(174, 48, 23, 30), Qt.AlignmentFlag.AlignCenter, '+')

    def touchpad(self, painter):
        pad = QRectF(65, 12, 196, 106)
        painter.setPen(QPen(BORDER, 1.2))
        painter.setBrush(INSET)
        painter.drawRoundedRect(pad, 13, 13)
        amount = next((key.split()[0] for key in self.keys if 'dedos' in key), '3')
        fingers = min(5, int(amount)) if amount.isdecimal() else 3
        direction = next((ARROWS[k] for k in self.keys if k in ARROWS), (1, 0))
        dx, dy = direction
        for index in range(fingers):
            x = 151 - (fingers - 1) * 10 + index * 20 if dy else 133 + index * 4
            y = 65 if dy else 65 - (fingers - 1) * 8 + index * 16
            tip = QPointF(x, y)
            self.capsule(painter, QRectF(x - 5, y - 5, 10, 10), active=True, radius=5)
            self.arrow(painter, tip + QPointF(dx * 7, dy * 7), tip + QPointF(dx * 36, dy * 36))


ART_STYLE = """
#shortcutPreview { background: #1e1e2e; border: 1px solid #313244; border-radius: 12px; }
#shortcutDevice { color: #cba6f7; font: 700 11px "JetBrainsMono Nerd Font"; }
#shortcutAction { color: #cdd6f4; font-size: 15px; font-weight: 750; }
#shortcutChord { color: #cba6f7; font: 700 11px "JetBrainsMono Nerd Font"; }
#previewNext { padding: 3px 7px; color: #cba6f7; border: 1px solid #45475a; }
#previewNext:hover { background: #313244; }
#shortcutRow { background: transparent; border: 1px solid transparent; border-radius: 4px; }
#shortcutRow:hover, #shortcutRow:focus { background: #262637; }
#shortcutRow:focus { border-color: #b4befe; }
#shortcutRow[pinned="true"] { border-color: #cba6f7; }
"""


class ShortcutRow(QFrame):
    inspected = Signal(object)
    chosen = Signal(object)

    def __init__(self, content, action, alternatives):
        super().__init__()
        self.action = action
        self.alternatives = alternatives
        self.setObjectName('shortcutRow')
        self.setFocusPolicy(Qt.FocusPolicy.StrongFocus)
        self.setCursor(Qt.CursorShape.PointingHandCursor)
        self.setAccessibleName(action + ', ' + ' o '.join(' + '.join(keys) for keys in alternatives))
        container = QVBoxLayout(self)
        container.setContentsMargins(2, 0, 0, 0)
        container.addLayout(content)

    def set_pinned(self, pinned):
        self.setProperty('pinned', pinned)
        self.style().unpolish(self)
        self.style().polish(self)

    def enterEvent(self, event):
        super().enterEvent(event)
        self.inspected.emit(self)

    def focusInEvent(self, event):
        super().focusInEvent(event)
        self.inspected.emit(self)

    def mousePressEvent(self, event):
        if event.button() == Qt.MouseButton.LeftButton:
            self.chosen.emit(self)
            event.accept()
        else:
            super().mousePressEvent(event)

    def keyPressEvent(self, event):
        if event.key() in (Qt.Key.Key_Return, Qt.Key.Key_Enter, Qt.Key.Key_Space):
            self.chosen.emit(self)
            event.accept()
        else:
            super().keyPressEvent(event)


class ShortcutPreview(QFrame):
    def __init__(self, pages):
        super().__init__()
        self.page = ''
        self.row = self.pinned = None
        self.alternative = 0
        self.setObjectName('shortcutPreview')
        body = QHBoxLayout(self)
        body.setContentsMargins(11, 6, 14, 6)
        body.setSpacing(14)
        self.drawing = DeviceDrawing()
        body.addWidget(self.drawing)
        details = QVBoxLayout()
        details.setSpacing(4)
        body.addLayout(details, 1)
        details.addStretch()
        self.device = self.text(details, 'shortcutDevice')
        self.action = self.text(details, 'shortcutAction')
        self.chord = self.text(details, 'shortcutChord')
        controls = QHBoxLayout()
        controls.setSpacing(8)
        details.addLayout(controls)
        self.hint = self.text(controls, 'hint')
        self.hint.setText('Pasa por un atajo o haz clic para fijarlo.')
        self.next = QPushButton('Otra combinación')
        self.next.setObjectName('previewNext')
        self.next.clicked.connect(self.cycle)
        controls.addWidget(self.next)
        details.addStretch()
        self.rows = []
        for index in range(pages.count()):
            rows = pages.widget(index).findChildren(ShortcutRow)
            self.rows.append(rows)
            for row in rows:
                row.inspected.connect(self.inspect)
                row.chosen.connect(self.pin)

    @staticmethod
    def text(layout, style):
        widget = QLabel()
        widget.setTextFormat(Qt.TextFormat.PlainText)
        widget.setObjectName(style)
        widget.setWordWrap(True)
        layout.addWidget(widget)
        return widget

    def choose_page(self, index, title):
        self.unpin()
        self.page = title
        self.row = None
        rows = self.rows[index]
        self.setVisible(bool(rows))
        if rows:
            self.select(rows[0])

    def inspect(self, row):
        if self.pinned is None and self.row is not row:
            self.select(row)

    def pin(self, row):
        if row is self.pinned:
            self.unpin()
        else:
            self.unpin()
            self.pinned = row
            row.set_pinned(True)
            self.hint.setText('Pulsa de nuevo para soltar.')
        if self.row is not row:
            self.select(row)

    def unpin(self):
        if self.pinned is not None:
            self.pinned.set_pinned(False)
            self.pinned = None
        self.hint.setText('Pasa por un atajo o haz clic para fijarlo.')

    def select(self, row):
        self.row, self.alternative = row, 0
        self.refresh()

    def cycle(self):
        self.alternative = (self.alternative + 1) % len(self.row.alternatives)
        self.refresh()

    def refresh(self):
        keys = self.row.alternatives[self.alternative]
        kind = device_kind(self.page, keys)
        self.device.setText(kind)
        self.action.setText(self.row.action)
        self.chord.setText(' + '.join(keys))
        self.next.setVisible(len(self.row.alternatives) > 1)
        if self.next.isVisible():
            self.next.setToolTip(f'Combinación {self.alternative + 1} de {len(self.row.alternatives)}')
        self.drawing.display(kind, keys)
