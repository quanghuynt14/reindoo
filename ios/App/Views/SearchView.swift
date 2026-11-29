import ReindooCore
import SwiftUI

struct SearchView: View {
    let model: SearchViewModel
    let title: String

    var body: some View {
        let state = model.state

        List {
            if !state.query.isEmpty {
                ForEach(state.completions, id: \.self) { row in
                    SearchRow(row: row) { model.send(.open(row.word, row.language)) }
                }
            } else if !state.recents.isEmpty {
                Section(state.recentsTitle) {
                        ForEach(state.recents, id: \.self) { row in
                            SearchRow(row: row) { model.send(.open(row.word, row.language)) }
                    }
                }
            }
        }
        .listStyle(.plain)
        .overlay {
            if let message = state.emptyMessage {
                ContentUnavailableView {
                    Label(state.prompt, systemImage: "text.magnifyingglass")
                } description: {
                    Text(message)
                }
            }
        }
        .navigationTitle(title)
        .searchable(
            text: Binding(get: { state.query }, set: { model.send(.setQuery($0)) }),
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: state.prompt
        )
        .toolbar {
            HerdToolbarItem()
            // Un seul bouton réglages : où chercher, et la langue des sens.
            // L'invite du champ dit déjà où l'on cherche.
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Section(state.searchInTitle) {
                        Picker(state.searchInTitle, selection: Binding(get: { state.language }, set: { model.send(.setLanguage($0)) })) {
                            ForEach(state.languages, id: \.language) { option in
                                Text(option.label).tag(option.language)
                            }
                        }
                        .pickerStyle(.inline)
                        .labelsHidden()
                    }
                    Section(state.meaningsTitle) {
                        Picker(state.meaningsTitle, selection: Binding(
                            get: { state.meanings.first(where: \.isSelected)?.language },
                            set: { model.send(.showLanguages($0)) }
                        )) {
                            ForEach(state.meanings, id: \.language) { option in
                                Text(option.label).tag(option.language)
                            }
                        }
                        .pickerStyle(.inline)
                        .labelsHidden()
                    }
                } label: {
                    Label(state.settingsTitle, systemImage: "slider.horizontal.3")
                }
                .accessibilityIdentifier("search.settings")
            }
        }
        .onSubmit(of: .search) { model.send(.submit) }
        .autocorrectionDisabled()
        .textInputAutocapitalization(.never)
        .sensoryFeedback(.selection, trigger: state.language)
        .sensoryFeedback(.selection, trigger: state.meanings)
        .onAppear { model.send(.appear) }
    }
}

/// Une ligne de recherche : le mot, et, quand les langues se mêlent, son
/// étiquette et sa première glose.
private struct SearchRow: View {
    let row: SearchViewModel.Row
    let action: () -> Void

    var body: some View {
        WordRow(word: row.word, detail: row.detail, badge: row.tag, action: action)
    }
}

/// Un mot qu'on peut ouvrir. Toute la ligne se touche.
struct WordRow: View {
    let word: String
    var detail: String?
    var badge: String?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .firstTextBaseline, spacing: Theme.gap) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(word)
                        .font(Theme.headword(.title3))
                        .foregroundStyle(.primary)
                    if let detail {
                        Text(detail)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                }
                Spacer(minLength: 0)
                if let badge {
                    Text(badge)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                // Le signe du système pour « ceci s'ouvre ».
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        // Dans une liste : des lignes moins hautes, alignées sur le grand titre
        // (16 pt), et pas de trait au-dessus
        // de la première.
        .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
        .listSectionSeparator(.hidden, edges: .top)
    }
}
