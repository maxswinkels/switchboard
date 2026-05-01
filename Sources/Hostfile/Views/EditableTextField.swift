import SwiftUI
import AppKit

struct EditableTextField: NSViewRepresentable {
    var placeholder: String
    @Binding var text: String
    var isBold: Bool = false
    var bordered: Bool = false
    var onEndEditing: (() -> Void)?

    func makeNSView(context: Context) -> NSTextField {
        let field: NSTextField

        if bordered {
            field = NSTextField()
            field.isBordered = false
            field.wantsLayer = true
            field.layer?.cornerRadius = 6
            field.layer?.borderWidth = 1
            field.layer?.borderColor = NSColor.separatorColor.cgColor
            field.backgroundColor = .controlBackgroundColor
            field.focusRingType = .none

            // Add padding via cell
            let cell = VerticallyCenteredTextFieldCell(textCell: "")
            cell.isEditable = true
            cell.isSelectable = true
            cell.drawsBackground = false
            cell.isBordered = false
            field.cell = cell
        } else {
            field = NSTextField()
            field.isBordered = false
            field.backgroundColor = .clear
            field.focusRingType = .none
        }

        field.placeholderString = placeholder
        field.stringValue = text
        field.font = NSFont.monospacedSystemFont(
            ofSize: NSFont.systemFontSize,
            weight: isBold ? .medium : .regular
        )
        field.delegate = context.coordinator
        return field
    }

    func updateNSView(_ nsView: NSTextField, context: Context) {
        if nsView.stringValue != text {
            nsView.stringValue = text
        }
        if nsView.wantsLayer, let layer = nsView.layer {
            layer.borderColor = NSColor.separatorColor.cgColor
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text, onEndEditing: onEndEditing)
    }

    class Coordinator: NSObject, NSTextFieldDelegate {
        var text: Binding<String>
        var onEndEditing: (() -> Void)?

        init(text: Binding<String>, onEndEditing: (() -> Void)?) {
            self.text = text
            self.onEndEditing = onEndEditing
        }

        func controlTextDidChange(_ obj: Notification) {
            guard let field = obj.object as? NSTextField else { return }
            text.wrappedValue = field.stringValue
        }

        func controlTextDidEndEditing(_ obj: Notification) {
            onEndEditing?()
        }
    }
}

class VerticallyCenteredTextFieldCell: NSTextFieldCell {
    override func drawingRect(forBounds rect: NSRect) -> NSRect {
        var newRect = super.drawingRect(forBounds: rect)
        let textSize = cellSize(forBounds: rect)
        let heightDelta = newRect.size.height - textSize.height
        if heightDelta > 0 {
            newRect.size.height -= heightDelta
            newRect.origin.y += heightDelta / 2
        }
        newRect.origin.x += 8
        newRect.size.width -= 16
        return newRect
    }

    override func edit(withFrame rect: NSRect, in controlView: NSView, editor textObj: NSText, delegate: Any?, event: NSEvent?) {
        super.edit(withFrame: drawingRect(forBounds: rect), in: controlView, editor: textObj, delegate: delegate, event: event)
    }

    override func select(withFrame rect: NSRect, in controlView: NSView, editor textObj: NSText, delegate: Any?, start selStart: Int, length selLength: Int) {
        super.select(withFrame: drawingRect(forBounds: rect), in: controlView, editor: textObj, delegate: delegate, start: selStart, length: selLength)
    }
}
