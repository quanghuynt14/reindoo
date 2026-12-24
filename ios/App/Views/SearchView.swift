import ReindooCore
import SwiftUI

struct SearchView: View {
    let model: SearchViewModel
    let title: String
    @State private var showsSettings = false
    @FocusState private var isTyping: Bool
    @Environment(\.scenePhase) private var scenePhase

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
            if let greeting = state.greeting {
                // Le logo de l'icône : rouge pour reindoo, à l'encre pour l'édition Hán.
                VStack(spacing: 18) {
                    Image("Logo").resizable().scaledToFit().frame(width: 104)
                        .accessibilityHidden(true)
                    GreetingLine(text: greeting, canExplain: state.canExplain) { model.send(.explain) }
                        .id(greeting)
                        .transition(.opacity)
                }
                .padding(.horizontal, 36)
                // Seule une ligne qui s'explique prend le doigt ; ailleurs, la
                // page baisse le clavier.
                .allowsHitTesting(state.canExplain)
            }
        }
        .sheet(isPresented: Binding(
            get: { model.state.explanation != nil },
            set: { if !$0 { model.send(.closeExplanation) } }
        )) {
            if let explanation = model.state.explanation {
                ExplanationSheet(explanation: explanation, listenLabel: state.listenLabel) { model.send(.openPoint($0)) }
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
        }
        // Tant qu'on n'a rien cherché, le bonjour tient lieu de titre.
        .navigationTitle(state.recents.isEmpty ? "" : title)
        .navigationBarTitleDisplayMode(state.recents.isEmpty ? .inline : .automatic)
        // Toucher ou faire défiler la page, hors du champ, baisse le clavier.
        // Le geste accompagne celui des lignes : un mot s'ouvre toujours.
        .scrollDismissesKeyboard(.immediately)
        .simultaneousGesture(TapGesture().onEnded { isTyping = false })
        // Le champ est en bas, sous le pouce. Il monte avec le clavier.
        .safeAreaInset(edge: .bottom, spacing: 0) {
            SearchBar(
                text: Binding(get: { state.query }, set: { model.send(.setQuery($0)) }),
                prompt: state.prompt, clearLabel: state.clearLabel, isTyping: $isTyping,
                clear: { model.send(.clear) }, submit: { model.send(.submit) }
            )
        }
        // Un mot s'ouvre, le clavier descend : Core le dit, le champ suit ;
        // sous le doigt, c'est Core qui l'apprend.
        .onChange(of: state.isFieldActive, initial: true) { _, active in
            if isTyping != active { isTyping = active }
        }
        .onChange(of: isTyping) { _, typing in
            if model.state.isFieldActive != typing { model.send(.setFieldActive(typing)) }
        }
        .toolbar {
            HerdToolbarItem()
            // Un seul bouton réglages. Il ouvre un petit panneau sous le
            // doigt : où l'on cherche → en quoi on lit.
            ToolbarItem(placement: .topBarTrailing) {
                Button { showsSettings = true } label: {
                    Label(state.settingsTitle, systemImage: "slider.horizontal.3")
                }
                .accessibilityIdentifier("search.settings")
                .popover(isPresented: $showsSettings) {
                    LanguageSettings(model: model)
                        .presentationCompactAdaptation(.popover)
                }
            }
        }
        // Rouverte le soir, l'app ne dit plus bonjour comme le matin.
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { model.send(.appear) }
        }
        .onAppear {
            model.send(.appear)
            #if DEBUG
            // `-settings` : le panneau ouvert, pour la capture.
            if ProcessInfo.processInfo.arguments.contains("-settings") { showsSettings = true }
            #endif
        }
    }
}

/// La ligne d'accueil. Soulignée de bleu ciel, comme une tournure dans une
/// conversation, quand elle s'explique.
private struct GreetingLine: View {
    let text: String
    let canExplain: Bool
    let explain: () -> Void

    var body: some View {
        Group {
            if canExplain {
                Button(action: explain) {
                    line.underline(true, color: Color(red: 0.36, green: 0.72, blue: 0.96)).lineSpacing(4).contentShape(.rect)
                }
                .buttonStyle(.plain)
            } else {
                line
            }
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityIdentifier("search.greeting")
    }

    private var line: Text { Text(text).font(.system(.title, design: .serif)) }
}

/// Ce que la ligne d'accueil a derrière elle : ses mots, leur sens, l'histoire.
/// Un mot du dictionnaire s'ouvre d'un toucher.
private struct ExplanationSheet: View {
    let explanation: SearchViewModel.Explanation
    let listenLabel: String
    let open: (Int) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(explanation.title)
                    .font(.system(.title2, design: .serif).weight(.bold))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                VStack(spacing: 0) {
                    ForEach(explanation.points) { point in
                        row(point)
                        if point.id != explanation.points.last?.id { Divider() }
                    }
                }
                Text(explanation.story)
                    .font(.callout)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 14))
            }
            .padding(Theme.margin).padding(.top, 10)
        }
        .accessibilityIdentifier("search.explanation")
    }

    private func row(_ point: SearchViewModel.Point) -> some View {
        HStack(spacing: 8) {
            Button { open(point.id) } label: {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(point.text).font(.system(.title3, design: .serif).weight(.semibold))
                            LanguageTag(point.tag)
                        }
                        Text(point.meaning).font(.subheadline).foregroundStyle(.secondary)
                    }
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    if point.word != nil {
                        Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
                            .accessibilityHidden(true)
                    }
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .allowsHitTesting(point.word != nil)
            .accessibilityIdentifier("search.explanation.\(point.id)")
            Button { Speaker.shared.say(point.text, in: point.language, asked: true) } label: {
                Image(systemName: "speaker.wave.2").foregroundStyle(.secondary).frame(width: 44, height: 44).contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(listenLabel)
        }
        .padding(.vertical, 8)
    }
}

/// Le champ de recherche, une pilule posée en bas de la page. Toute la pilule
/// se touche, pas seulement le texte.
private struct SearchBar: View {
    @Binding var text: String
    let prompt: String
    let clearLabel: String
    var isTyping: FocusState<Bool>.Binding
    let clear: () -> Void
    let submit: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            TextField(prompt, text: $text)
                .focused(isTyping)
                .submitLabel(.search)
                .onSubmit(submit)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .accessibilityIdentifier("search.field")
            if !text.isEmpty {
                Button {
                    clear()
                    isTyping.wrappedValue = true
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                        .frame(width: 44, height: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(clearLabel)
                .accessibilityIdentifier("search.clear")
                .padding(.trailing, -12)
            }
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 50)
        .contentShape(.capsule)
        .onTapGesture { isTyping.wrappedValue = true }
        .modifier(FloatingPill())
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }
}

/// La pilule flotte sur la liste, sans bande grise derrière : le même verre que
/// la barre d'onglets et le bouton des réglages.
private struct FloatingPill: ViewModifier {
    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: .capsule)
        } else {
            plain(content)
        }
        #else
        plain(content)
        #endif
    }

    private func plain(_ content: Content) -> some View {
        content
            .background(.regularMaterial, in: .capsule)
            .overlay(Capsule().strokeBorder(Color(.separator).opacity(0.5), lineWidth: 0.5))
            .shadow(color: .black.opacity(0.1), radius: 10, y: 3)
    }
}

/// Deux colonnes de trois langues, une flèche entre elles. Toucher coche ;
/// maintenir et glisser range. Le haut passe devant.
private struct LanguageSettings: View {
    let model: SearchViewModel

    var body: some View {
        let state = model.state
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 4) {
                LanguageColumn(
                    title: state.searchInTitle, options: state.searchLanguages, id: "search",
                    toggle: { model.send(.toggleSearch($0)) },
                    move: { model.send(.moveSearch(from: $0, to: $1)) }
                )
                Image(systemName: "arrow.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.top, 62)
                    .accessibilityHidden(true)
                LanguageColumn(
                    title: state.meaningsTitle, options: state.meaningLanguages, id: "meanings",
                    toggle: { model.send(.toggleMeaning($0)) },
                    move: { model.send(.moveMeaning(from: $0, to: $1)) }
                )
            }
            Text(state.reorderHint)
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 12)
        }
        .padding(.vertical, 12)
        .frame(width: 372)
        .sensoryFeedback(.selection, trigger: state.searchLanguages)
        .sensoryFeedback(.selection, trigger: state.meaningLanguages)
    }
}

private struct LanguageColumn: View {
    let title: String
    let options: [SearchViewModel.LanguageOption]
    let id: String
    let toggle: (Language) -> Void
    let move: (Int, Int) -> Void
    private static let row: CGFloat = 46

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 10)
            List {
                ForEach(options, id: \.language) { option in
                    HStack(spacing: 6) {
                        // La poignée dit qu'on peut glisser.
                        Image(systemName: "line.3.horizontal")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                            .accessibilityHidden(true)
                        Text(option.label)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                        Spacer(minLength: 0)
                        Image(systemName: "checkmark")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(.tint)
                            .opacity(option.isSelected ? 1 : 0)
                    }
                    .frame(height: Self.row)
                    .contentShape(.rect)
                    .onTapGesture { toggle(option.language) }
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(option.isSelected ? [.isButton, .isSelected] : .isButton)
                    .accessibilityIdentifier("\(id).\(option.language.rawValue)")
                    .listRowInsets(EdgeInsets(top: 0, leading: 10, bottom: 0, trailing: 10))
                }
                .onMove { source, destination in
                    if let from = source.first { move(from, destination) }
                }
            }
            .listStyle(.plain)
            .scrollDisabled(true)
            // Des lignes de hauteur fixe, sans marge de défilement : les
            // trois tiennent, la troisième n'est plus coupée.
            .environment(\.defaultMinListRowHeight, Self.row)
            .contentMargins(.vertical, 0, for: .scrollContent)
            .frame(height: Self.row * 3 + 2)
        }
    }
}

/// Une ligne de recherche : le mot, son étiquette quand les langues se
/// mêlent, et son sens dans les langues cochées.
private struct SearchRow: View {
    let row: SearchViewModel.Row
    let action: () -> Void

    var body: some View {
        WordRow(word: row.word, meanings: row.meanings, badge: row.tag, action: action)
    }
}

/// Un mot qu'on peut ouvrir. Toute la ligne se touche.
struct WordRow: View {
    let word: String
    var detail: String?
    /// Une ligne par langue de sens, chacune derrière son étiquette.
    var meanings: [SearchViewModel.Meaning] = []
    var badge: String?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .firstTextBaseline, spacing: Theme.gap) {
                VStack(alignment: .leading, spacing: 2) {
                    // La langue du mot, contre le mot ; celle de chaque
                    // sens, devant le sens. Au bord droit, loin de tout,
                    // on ne savait plus ce qu'elle désignait.
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(word)
                            .font(Theme.headword(.title3))
                            .foregroundStyle(.primary)
                        if let badge { LanguageTag(badge) }
                    }
                    if let detail {
                        Text(detail)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                    ForEach(meanings, id: \.self) { meaning in
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            if let tag = meaning.tag { LanguageTag(tag) }
                            Text(meaning.text)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .lineLimit(meanings.count > 1 ? 1 : 2)
                        }
                    }
                }
                Spacer(minLength: 0)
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
