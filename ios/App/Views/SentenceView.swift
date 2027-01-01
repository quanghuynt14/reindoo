import ReindooCore
import SwiftUI

/// La phrase où l'on a vu un mot, le mot en gras.
enum SentenceStyle {
    static func text(_ sentence: SentenceState) -> AttributedString {
        var word = AttributedString(sentence.word)
        word.inlinePresentationIntent = .stronglyEmphasized
        return AttributedString(sentence.before) + word + AttributedString(sentence.after)
    }
}

/// Le bouton « Coller » d'iOS : lui seul lit le presse-papiers sans que le
/// système demande la permission. Il s'éteint quand rien n'est copié.
struct PasteSentenceButton: View {
    let paste: @MainActor @Sendable (String) -> Void

    var body: some View {
        // iOS peut rendre le texte hors de l'acteur principal.
        PasteButton(payloadType: String.self) { @Sendable [paste] texts in
            guard let text = texts.first else { return }
            Task { @MainActor in paste(text) }
        }
        .labelStyle(.iconOnly)
        .buttonBorderShape(.capsule)
    }
}

/// Une phrase collée. On touche le mot qu'on ne connaît pas.
struct PassageSheet: View {
    let passage: Passage
    let title: String
    let open: (Int) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(title)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .accessibilityAddTraits(.isHeader)
                // Chaque mot est un lien, à l'encre du texte : le titre dit
                // qu'on les touche.
                Text(words)
                    .font(.system(.title2, design: .serif))
                    .lineSpacing(8)
                    .tint(Color.primary)
                    .fixedSize(horizontal: false, vertical: true)
                    .environment(\.openURL, OpenURLAction { url in
                        if let id = Int(url.lastPathComponent) { open(id) }
                        return .handled
                    })
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Theme.margin)
            .padding(.top, 10)
        }
        .accessibilityIdentifier("search.passage")
    }

    private var words: AttributedString {
        passage.pieces.reduce(into: AttributedString()) { out, piece in
            var part = AttributedString(piece.text)
            if piece.isWord {
                part.link = URL(string: "reindoo://word/\(piece.id)")
                part.foregroundColor = Color.primary
            }
            out += part
        }
    }
}

/// Écrire ou coller la phrase où l'on a vu le mot.
struct SentenceEditorSheet: View {
    let editor: EntryViewModel.SentenceEditor
    let write: @MainActor @Sendable (String) -> Void
    let save: () -> Void
    let close: () -> Void
    @FocusState private var isWriting: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .trailing, spacing: Theme.gap) {
                    TextField(
                        editor.prompt, text: Binding(get: { editor.text }, set: { write($0) }), axis: .vertical
                    )
                    .font(Theme.entryBody)
                    .lineLimit(4...12)
                    .focused($isWriting)
                    .padding(14)
                    .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 14))
                    .accessibilityIdentifier("sentence.field")
                    if editor.text.isEmpty { PasteSentenceButton(paste: write) }
                }
                .padding(Theme.margin)
            }
            .navigationTitle(editor.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(editor.cancelLabel, action: close) }
                ToolbarItem(placement: .confirmationAction) {
                    Button(editor.saveLabel, action: save).accessibilityIdentifier("sentence.save")
                }
            }
        }
        .presentationDetents([.medium, .large])
        .onAppear { isWriting = true }
    }
}
