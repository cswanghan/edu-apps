import SwiftUI
import UIKit

struct ClozeTextEditor: UIViewRepresentable {
    @Binding var text: String
    @Binding var selection: NSRange

    func makeUIView(context: Context) -> UITextView {
        let view = UITextView()
        view.font = .preferredFont(forTextStyle: .body)
        view.adjustsFontForContentSizeCategory = true
        view.backgroundColor = .clear
        view.accessibilityLabel = String(localized: "cardseq.cloze.source")
        view.delegate = context.coordinator
        return view
    }

    func updateUIView(_ view: UITextView, context: Context) {
        context.coordinator.editor = self
        if view.text != text {
            view.text = text
            if NSMaxRange(selection) <= (text as NSString).length { view.selectedRange = selection }
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UITextViewDelegate {
        var editor: ClozeTextEditor
        init(_ editor: ClozeTextEditor) { self.editor = editor }

        func textViewDidChange(_ textView: UITextView) { editor.text = textView.text }
        func textViewDidChangeSelection(_ textView: UITextView) {
            if editor.selection != textView.selectedRange { editor.selection = textView.selectedRange }
        }
    }
}
