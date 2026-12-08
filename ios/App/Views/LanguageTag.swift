import SwiftUI

/// La marque d'une langue, partout la même : son code (FR, EN, VI) dans un
/// cadre fin, posé contre le texte qu'il désigne. Devant un sens, il dit la
/// langue du sens ; après un mot, la langue du mot. Une seule forme, un seul
/// sens : l'œil apprend à la lire une fois.
struct LanguageTag: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.caption2.weight(.bold).monospaced())
            .foregroundStyle(.secondary)
            .padding(.horizontal, 5)
            .padding(.vertical, 1)
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(.tertiary, lineWidth: 1))
            .accessibilityHidden(true)
    }
}
