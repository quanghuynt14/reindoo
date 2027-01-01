import ReindooCore
import SwiftUI
import UIKit

struct SearchView: View {
    let model: SearchViewModel
    @State private var showsSettings = false
    @FocusState private var isTyping: Bool
    /// La page est là, ou elle revient pour de bon : le doigt l'a lâchée.
    @State private var isBack = false
    /// Le haut du clavier à l'écran ; nil : il est baissé.
    @State private var keyboardTop: CGFloat?
    /// Le bas de la page, au-dessus de la barre d'onglets.
    @State private var pageBottom: CGFloat = 0
    /// La place que le champ prend au bas de la liste.
    @State private var barHeight: CGFloat = 66
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        let state = model.state

        List {
            if !state.query.isEmpty {
                ForEach(state.completions, id: \.self) { row in
                    SearchRow(row: row) { model.send(.open(row.word, row.language)) }
                }
            } else {
                ForEach(state.recents, id: \.self) { row in
                    SearchRow(row: row) { model.send(.open(row.word, row.language)) }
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
        // Pas de titre : l'onglet dit déjà « Từ điển ».
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        // Toucher ou faire défiler la page, hors du champ, baisse le clavier.
        // Le geste accompagne celui des lignes : un mot s'ouvre toujours.
        .scrollDismissesKeyboard(.immediately)
        .simultaneousGesture(TapGesture().onEnded { isTyping = false })
        // La liste garde sa marge et passe derrière le verre du champ.
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Color.clear.frame(height: barHeight).allowsHitTesting(false).accessibilityHidden(true)
        }
        // Le champ est en bas, sous le pouce. Le clavier se lève pendant que la
        // page revient, et SwiftUI, alors, ne monte pas le champ : on le monte
        // nous-mêmes, toujours. Lui seul ignore le clavier : posé sur la page
        // entière, `ignoresSafeArea` coupait la liste net au-dessus du champ.
        .overlay {
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                SearchBar(
                    text: Binding(get: { state.query }, set: { model.send(.setQuery($0)) }),
                    prompt: state.prompt, clearLabel: state.clearLabel,
                    hideKeyboardLabel: state.hideKeyboardLabel, isTyping: $isTyping,
                    clear: { model.send(.clear) }, submit: { model.send(.submit) },
                    paste: state.canPaste ? { model.send(.paste($0)) } : nil
                )
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { barHeight = $0 }
                .padding(.bottom, keyboardTop.map { max(0, pageBottom - $0) } ?? 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY } action: { pageBottom = $0 }
            .ignoresSafeArea(.keyboard, edges: .bottom)
        }
        // Un mot s'ouvre, le clavier descend ; on revient, il se lève : Core le
        // dit, le champ suit ; sous le doigt, c'est Core qui l'apprend.
        .onChange(of: state.isFieldActive, initial: true) { _, active in
            if active { raiseKeyboard() } else if isTyping { isTyping = false }
        }
        // Sur un fond à part : deux feuilles sur la même vue se gênent.
        .background {
            Color.clear.sheet(isPresented: Binding(
                get: { model.state.passage != nil },
                set: { if !$0 { model.send(.closePassage) } }
            )) {
                passageSheet
            }
        }
        .background {
            ReturnProbe { back in
                isBack = back
                guard back else { return }
                model.send(.returning)
                raiseKeyboard()
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { follow($0) }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            withAnimation(Self.keyboardMove) { keyboardTop = nil }
        }
        .onDisappear { model.send(.covered) }
        .onChange(of: isTyping) { _, typing in
            if model.state.isFieldActive != typing { model.send(.setFieldActive(typing)) }
        }
        .toolbar {
            HerdToolbarItem()
            // Un seul bouton réglages : ce qu'on tape, et en quoi on le lit.
            ToolbarItem(placement: .topBarTrailing) {
                Button { showsSettings = true } label: {
                    Label(state.settingsTitle, systemImage: "slider.horizontal.3")
                }
                .accessibilityIdentifier("search.settings")
                .sheet(isPresented: $showsSettings) {
                    LanguageSettings(model: model)
                        .presentationDetents([.large])
                        .presentationDragIndicator(.visible)
                }
            }
        }
        // Rouverte le soir, l'app ne dit plus bonjour comme le matin.
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { model.send(.appear) }
        }
        .onAppear {
            #if DEBUG
            // `-settings` : le panneau ouvert, pour la capture.
            if ProcessInfo.processInfo.arguments.contains("-settings") { showsSettings = true }
            #endif
        }
    }

    @ViewBuilder private var passageSheet: some View {
        if let passage = model.state.passage {
            PassageSheet(passage: passage, title: model.state.passageTitle) { model.send(.openWord($0)) }
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    /// Le mouvement du clavier d'iOS.
    private static let keyboardMove = Animation.interpolatingSpring(mass: 3, stiffness: 1000, damping: 500)

    private func follow(_ note: Notification) {
        guard let frame = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
        withAnimation(Self.keyboardMove) { keyboardTop = frame.minY }
    }

    /// Au tour de boucle suivant : la transition est lancée.
    private func raiseKeyboard() {
        guard isBack, !isTyping else { return }
        Task { @MainActor in
            if isBack, model.state.isFieldActive { isTyping = true }
        }
    }
}

/// Dit que la page revient, dès que c'est sûr : au début du retour avec le
/// bouton ; quand le doigt lâche, avec le geste, et jamais s'il renonce.
private struct ReturnProbe: UIViewControllerRepresentable {
    let changed: (Bool) -> Void

    final class Probe: UIViewController {
        var changed: ((Bool) -> Void)?

        override func viewWillAppear(_ animated: Bool) {
            super.viewWillAppear(animated)
            // Sans transition, `viewDidAppear` suit aussitôt.
            guard let transition = transitionCoordinator else { return }
            if transition.isInteractive {
                transition.notifyWhenInteractionChanges { [weak self] context in
                    if !context.isInteractive, !context.isCancelled { self?.changed?(true) }
                }
            } else {
                // Pas pendant que SwiftUI met la page en place.
                Task { [weak self] in self?.changed?(true) }
            }
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            changed?(true)
        }

        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            changed?(false)
        }
    }

    func makeUIViewController(context: Context) -> Probe {
        let probe = Probe()
        probe.view.backgroundColor = .clear
        probe.changed = changed
        return probe
    }

    func updateUIViewController(_ probe: Probe, context: Context) { probe.changed = changed }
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
    let hideKeyboardLabel: String
    var isTyping: FocusState<Bool>.Binding
    let clear: () -> Void
    let submit: () -> Void
    /// Coller la phrase où l'on a lu un mot ; nil : l'édition ne le fait pas.
    let paste: (@MainActor @Sendable (String) -> Void)?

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
            if text.isEmpty, let paste {
                PasteSentenceButton(paste: paste)
                    .controlSize(.small)
                    .accessibilityIdentifier("search.paste")
            }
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
            } else if isTyping.wrappedValue {
                // Champ vide, clavier levé : la place de la croix sert à le baisser.
                // Sur une liste pleine, toucher ailleurs ouvrirait un mot.
                Button { isTyping.wrappedValue = false } label: {
                    Image(systemName: "chevron.down")
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)
                        .frame(width: 44, height: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(hideKeyboardLabel)
                .accessibilityIdentifier("search.hideKeyboard")
                .padding(.trailing, -12)
            }
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 50)
        .contentShape(.capsule)
        .onTapGesture { isTyping.wrappedValue = true }
        // Glisser le champ vers le bas baisse le clavier, même un mot à moitié
        // tapé. Mesuré à l'écran : le champ descend avec le clavier.
        .simultaneousGesture(DragGesture(minimumDistance: 16, coordinateSpace: .global).onChanged { drag in
            let down = drag.translation.height
            if isTyping.wrappedValue, down > 24, down > abs(drag.translation.width) * 1.5 {
                isTyping.wrappedValue = false
            }
        })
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

/// Le panneau des langues, de haut en bas : ce qu'on tape, en quoi on le lit,
/// et ce que ça donne. Toucher coche ; maintenir et glisser range.
private struct LanguageSettings: View {
    let model: SearchViewModel

    var body: some View {
        let state = model.state
        NavigationStack {
            List {
                Section {
                    LanguageRows(
                        options: state.searchLanguages, id: "search",
                        toggle: { model.send(.toggleSearch($0)) },
                        move: { model.send(.moveSearch(from: $0, to: $1)) }
                    )
                } header: { Text(state.searchInTitle).textCase(nil) } footer: { Text(state.searchHint) }
                Section {
                    LanguageRows(
                        options: state.meaningLanguages, id: "meanings",
                        toggle: { model.send(.toggleMeaning($0)) },
                        move: { model.send(.moveMeaning(from: $0, to: $1)) }
                    )
                } header: { Text(state.meaningsTitle).textCase(nil) } footer: { Text(state.reorderHint) }
                // « EN → VI FR » : les onglets qu'un mot anglais ouvrira.
                Section {
                    ForEach(state.routes, id: \.from) { route in
                        HStack(spacing: 10) {
                            LanguageTag(route.from)
                            Image(systemName: "arrow.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.secondary)
                            ForEach(route.to, id: \.self) { LanguageTag($0) }
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(route.from) → \(route.to.joined(separator: ", "))")
                    }
                } header: { Text(state.routesTitle).textCase(nil) }
            }
            .navigationTitle(state.settingsTitle)
            .navigationBarTitleDisplayMode(.inline)
        }
        .sensoryFeedback(.selection, trigger: state.searchLanguages)
        .sensoryFeedback(.selection, trigger: state.meaningLanguages)
    }
}

private struct LanguageRows: View {
    let options: [SearchViewModel.LanguageOption]
    let id: String
    let toggle: (Language) -> Void
    let move: (Int, Int) -> Void

    var body: some View {
        ForEach(options, id: \.language) { option in
            HStack(spacing: 12) {
                Image(systemName: option.isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(option.isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(.tertiary))
                Text(option.label)
                Spacer(minLength: 0)
                // La poignée dit qu'on peut glisser.
                Image(systemName: "line.3.horizontal")
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .contentShape(.rect)
            .onTapGesture { toggle(option.language) }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(option.isSelected ? [.isButton, .isSelected] : .isButton)
            .accessibilityIdentifier("\(id).\(option.language.rawValue)")
        }
        .onMove { source, destination in
            if let from = source.first { move(from, destination) }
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
