import ReindooCore
import SwiftUI

/// Le même papier et le même crayon que les autres dessins de l'app.
private let paper = Color(red: 0.99, green: 0.97, blue: 0.93)
private let pencil = Color(red: 0.2, green: 0.13, blue: 0.11)
/// Les tournures : en bleu, sur un trait bleu ciel. Le rouge se lisait comme
/// une faute ; un fond, lui, dépassait du texte à chaque retour à la ligne.
private let sky = Color(red: 0.02, green: 0.42, blue: 0.72)
private let skyLine = Color(red: 0.36, green: 0.72, blue: 0.96)

/// Une conversation plein écran, dès l'ouverture de l'onglet. Le doigt monte :
/// la réplique suivante arrive par le bas. Il part à gauche : l'histoire
/// suivante ; à droite : celle d'avant.
struct DialogueView: View {
    let model: DialogueViewModel

    @State private var pull: CGSize = .zero
    /// D'où entre l'histoire suivante : du bas quand on avance, de la droite
    /// quand on la passe, de la gauche ou du haut quand on revient.
    @State private var entrance: Edge = .bottom
    @AppStorage("reel.readAloud") private var readAloud = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private static let pace = Animation.smooth(duration: 0.38)
    /// Les répliques gardées à l'écran, avec leur traduction : on relit sans
    /// revenir en arrière. Celles qui dépassent glissent sous le titre.
    private static let visible = 5

    var body: some View {
        let state = model.state

        ZStack {
            // L'histoire entière glisse quand on en change ; dans une histoire,
            // le décor ne bouge pas.
            story(state)
                .id(state.id)
                .transition(reduceMotion ? .opacity : .asymmetric(
                    insertion: .move(edge: entrance), removal: .move(edge: entrance.opposite)
                ))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(paper.ignoresSafeArea())
        .contentShape(.rect)
        .simultaneousGesture(swipe)
        .foregroundStyle(pencil)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        // Le papier est clair, même la nuit : l'heure reste lisible.
        .toolbarColorScheme(.light, for: .navigationBar)
        .toolbar { controls(state) }
        .task { await SketchCache.shared.warm(Still.all) }
        .onAppear {
            model.send(.appear)
            if state.bubbles.count == 1 { read(state.bubbles.last) }
        }
        .onChange(of: state.bubbles.last?.id) { _, _ in read(model.state.bubbles.last) }
        .onDisappear { Speaker.shared.stop() }
        .sensoryFeedback(.selection, trigger: state.bubbles.count)
        .sheet(isPresented: Binding(
            get: { model.state.phrase != nil || model.state.isListOpen },
            set: { if !$0 { model.send(.closeList) } }
        )) {
            // Une seule feuille : la liste, et la tournure qu'on y touche.
            Group {
                if let phrase = model.state.phrase {
                    PhraseSheet(phrase: phrase, state: model.state) {
                        withAnimation(Self.pace) { model.send(.closePhrase) }
                    }
                } else {
                    PhraseList(state: model.state) { id in
                        withAnimation(Self.pace) { model.send(.openPhrase(id)) }
                    }
                }
            }
            .foregroundStyle(pencil)
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
            .presentationBackground(paper)
        }
        .accessibilityScrollAction { edge in
            switch edge {
            case .bottom: move(.advance)
            case .top: move(.rewind)
            case .leading: move(.previous)
            case .trailing: move(.skip)
            }
        }
    }

    // MARK: Les gestes

    private var swipe: some Gesture {
        DragGesture(minimumDistance: 14)
            .onChanged { value in
                let (x, y) = (value.translation.width, value.translation.height)
                // L'écran suit un peu le doigt : on sent que le geste est pris.
                pull = abs(x) > abs(y) ? CGSize(width: x * 0.5, height: 0) : CGSize(width: 0, height: y * 0.18)
            }
            .onEnded { value in
                let (x, y) = (value.predictedEndTranslation.width, value.predictedEndTranslation.height)
                if abs(x) > abs(y) {
                    if x < -120 { move(.skip) } else if x > 120 { move(.previous) } else { settle() }
                } else if y < -80 {
                    move(.advance)
                } else if y > 80 {
                    move(.rewind)
                } else {
                    settle()
                }
            }
    }

    private func settle() { withAnimation(Self.pace) { pull = .zero } }

    private func move(_ action: DialogueViewModel.Action) {
        entrance = switch action {
        case .skip: .trailing
        case .previous: .leading
        case .rewind: .top
        default: .bottom
        }
        withAnimation(Self.pace) {
            pull = .zero
            model.send(action)
        }
    }

    private func read(_ bubble: DialogueViewModel.Bubble?) {
        guard readAloud, let bubble, model.state.recap == nil else { return }
        Speaker.shared.say(bubble.text, in: .french)
    }

    // MARK: L'histoire

    private func story(_ state: DialogueViewModel.State) -> some View {
        VStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 10) {
                progress(state)
                VStack(alignment: .leading, spacing: 2) {
                    Text(state.storyTitle).font(.system(.title3, design: .serif).weight(.bold))
                    if state.showsGloss { Text(state.storyGloss).font(.subheadline).opacity(0.7) }
                }
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(paper.opacity(0.85), in: .rect(cornerRadius: 14))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let recap = state.recap {
                Spacer(minLength: 0)
                recapCard(recap, state)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                Spacer(minLength: 0)
            } else {
                // Posées en bas, comme une discussion ; le haut s'efface.
                Color.clear
                    .overlay(alignment: .bottom) {
                        bubbles(state).fixedSize(horizontal: false, vertical: true)
                    }
                    .clipped()
                    .mask {
                        VStack(spacing: 0) {
                            LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom).frame(height: 28)
                            Color.black
                        }
                    }
            }
            // Absent, il ne garde pas sa place : elle revient aux répliques.
            if !state.hint.isEmpty {
                Label { Text(state.hint) } icon: { Hand.glyph(.up, size: 14) }
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(paper.opacity(0.85), in: .capsule)
                    .transition(.opacity)
            }
        }
        .padding(.horizontal, Theme.margin)
        .padding(.bottom, 14)
        .offset(pull)
        .background { SketchView(.backdrop(state.motif)).ignoresSafeArea() }
    }

    /// Un trait par réplique, comme une story : on sait où l'on en est.
    private func progress(_ state: DialogueViewModel.State) -> some View {
        HStack(spacing: 4) {
            ForEach(0..<state.lineCount, id: \.self) { index in
                Capsule().fill(pencil.opacity(index < state.bubbles.count ? 0.75 : 0.18)).frame(height: 4)
            }
        }
        .accessibilityHidden(true)
    }

    private func bubbles(_ state: DialogueViewModel.State) -> some View {
        let shown = Array(state.bubbles.suffix(Self.visible))
        return VStack(spacing: 14) {
            ForEach(shown) { bubble in
                let isLast = bubble.id == shown.last?.id
                BubbleRow(bubble: bubble, isLast: isLast, showsGloss: state.showsGloss, listenLabel: state.listenLabel) {
                    model.send(.openPhrase($0))
                }
                .opacity(isLast ? 1 : 0.86)
                .transition(reduceMotion ? .opacity : .asymmetric(
                    insertion: .move(edge: .bottom).combined(with: .opacity), removal: .opacity
                ))
            }
        }
    }

    private func recapCard(_ phrases: [DialogueViewModel.PhraseState], _ state: DialogueViewModel.State) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(state.recapTitle).font(.headline).padding(.bottom, 6)
            PhraseRows(phrases: phrases, id: "dialogue.recap") { model.send(.openPhrase($0)) }
        }
        .padding(18)
        .background(paper.opacity(0.94), in: .rect(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(pencil.opacity(0.22)))
    }

    @ToolbarContentBuilder
    private func controls(_ state: DialogueViewModel.State) -> some ToolbarContent {
        BareToolbarItem(placement: .topBarTrailing) {
            round("book", state.listLabel, "dialogue.list") { model.send(.openList) }
        }
        BareToolbarItem(placement: .topBarTrailing) {
            round(state.showsGloss ? "captions.bubble.fill" : "captions.bubble", state.glossLabel, "dialogue.gloss") { move(.toggleGloss) }
        }
        BareToolbarItem(placement: .topBarTrailing) {
            round("forward.end", state.skipLabel, "dialogue.skip") { move(.skip) }
        }
    }

    private func round(_ image: String, _ label: String, _ id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: image)
                .font(.body.weight(.semibold))
                .foregroundStyle(pencil)
                .frame(width: 40, height: 40)
                .background(paper.opacity(0.85), in: .circle)
        }
        .accessibilityLabel(label)
        .accessibilityIdentifier(id)
    }
}

/// Une réplique et celui qui la dit. Le texte garde sa taille quand la suivante
/// arrive : rétréci en route, il se recoupait et ses mots se chevauchaient.
private struct BubbleRow: View {
    let bubble: DialogueViewModel.Bubble
    let isLast: Bool
    let showsGloss: Bool
    let listenLabel: String
    let open: (Int) -> Void

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            if bubble.isLeading { head } else { Spacer(minLength: 24) }
            VStack(alignment: .leading, spacing: 8) {
                Text(line)
                    .font(.system(.title3, design: .serif).weight(.semibold))
                    .tint(sky)
                    .fixedSize(horizontal: false, vertical: true)
                    // Les tournures sont des liens : on les touche dans la phrase.
                    .environment(\.openURL, OpenURLAction { url in
                        if let id = Int(url.lastPathComponent) { open(id) }
                        return .handled
                    })
                if showsGloss || isLast {
                    HStack(alignment: .bottom, spacing: 4) {
                        if showsGloss {
                            Text(bubble.gloss).font(.callout).opacity(0.78).fixedSize(horizontal: false, vertical: true)
                        }
                        if isLast {
                            Spacer(minLength: 0)
                            Button { Speaker.shared.say(bubble.text, in: .french, asked: true) } label: {
                                Hand.glyph(.speaker, size: 20).frame(width: 44, height: 24, alignment: .bottomTrailing)
                                    // Petit à l'œil, large sous le doigt.
                                    .contentShape(Rectangle().inset(by: -10))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(listenLabel)
                        }
                    }
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 12)
            .background(paper.opacity(0.94), in: .rect(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(pencil.opacity(0.22)))
            if bubble.isLeading { Spacer(minLength: 24) } else { head }
        }
    }

    private var line: AttributedString {
        bubble.segments.reduce(into: AttributedString()) { out, segment in
            var part = AttributedString(segment.text)
            if let id = segment.phrase {
                part.link = URL(string: "reindoo://phrase/\(id)")
                part.foregroundColor = sky
                part.underlineStyle = Text.LineStyle(pattern: .solid, color: skyLine)
            }
            out += part
        }
    }

    @ViewBuilder
    private var head: some View {
        if let species = Species(rawValue: bubble.species) {
            let size: CGFloat = 64
            SketchView(.head(.animal(species, isLast ? .happy : .calm)))
                .frame(width: size, height: size)
                .clipShape(.circle)
                .overlay(Circle().stroke(pencil.opacity(0.25)))
        }
    }
}

/// Les tournures, une par ligne : à la fin de l'histoire, et dans la feuille.
private struct PhraseRows: View {
    let phrases: [DialogueViewModel.PhraseState]
    let id: String
    let open: (Int) -> Void

    var body: some View {
        ForEach(phrases) { phrase in
            Button { open(phrase.id) } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(phrase.text).font(.system(.title3, design: .serif).weight(.semibold))
                        Text(phrase.vietnamese).font(.subheadline).opacity(0.75)
                    }
                    .multilineTextAlignment(.leading)
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).opacity(0.4)
                }
                .padding(.vertical, 8)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("\(id).\(phrase.id)")
            if phrase.id != phrases.last?.id { Divider().overlay(pencil.opacity(0.2)) }
        }
    }
}

/// Les tournures de l'histoire, ouvertes d'un bouton : on l'a lue, on a
/// oublié, on vient seulement vérifier.
private struct PhraseList: View {
    let state: DialogueViewModel.State
    let open: (Int) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 4) {
                Text(state.listLabel).font(.title3.weight(.bold))
                Text(state.storyTitle).font(.system(.subheadline, design: .serif)).opacity(0.7).padding(.bottom, 8)
                PhraseRows(phrases: state.phrases, id: "dialogue.list", open: open)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Theme.margin).padding(.top, 10)
        }
    }
}

/// La tournure touchée : son sens dans les deux langues, son piège, un exemple.
private struct PhraseSheet: View {
    let phrase: DialogueViewModel.PhraseState
    let state: DialogueViewModel.State
    let back: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if state.isListOpen {
                    Button(action: back) {
                        Label(state.listLabel, systemImage: "chevron.left").font(.subheadline.weight(.semibold))
                            .frame(minHeight: 44).contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("dialogue.list.back")
                }
                HStack(alignment: .top) {
                    Text(phrase.text).font(.system(.title, design: .serif).weight(.bold)).fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 8)
                    listen(phrase.text)
                }
                if let register = phrase.register {
                    Text(register).font(.caption.weight(.semibold))
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(pencil.opacity(0.1), in: .capsule)
                }
                meaning("VI", phrase.vietnamese)
                meaning("EN", phrase.english)
                if let note = phrase.note {
                    Text(note).font(.callout).fixedSize(horizontal: false, vertical: true)
                        .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(red: 1, green: 0.95, blue: 0.78), in: .rect(cornerRadius: 14))
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(state.exampleTitle).font(.caption.weight(.bold)).opacity(0.6)
                    HStack(alignment: .top) {
                        Text(phrase.example).font(.system(.body, design: .serif).weight(.semibold)).fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 8)
                        listen(phrase.example)
                    }
                    Text(phrase.exampleGloss).font(.callout).opacity(0.75)
                }
            }
            .padding(Theme.margin).padding(.top, 10)
        }
        .accessibilityIdentifier("dialogue.phrase")
    }

    private func meaning(_ tag: String, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            LanguageTag(tag)
            Text(text).font(.title3).fixedSize(horizontal: false, vertical: true)
        }
    }

    private func listen(_ text: String) -> some View {
        Button { Speaker.shared.say(text, in: .french, asked: true) } label: {
            Hand.glyph(.speaker, size: 22).frame(width: 44, height: 44).background(pencil.opacity(0.08), in: .circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(state.listenLabel)
    }
}

private extension Edge {
    var opposite: Edge {
        switch self {
        case .top: .bottom
        case .bottom: .top
        case .leading: .trailing
        case .trailing: .leading
        }
    }
}
