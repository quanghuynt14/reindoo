import ReindooCore
import SwiftUI

/// Le même papier et le même crayon que les autres dessins de l'app.
private let paper = Color(red: 0.99, green: 0.97, blue: 0.93)
private let pencil = Color(red: 0.2, green: 0.13, blue: 0.11)
/// Les tournures : en bleu, sur un trait bleu ciel. Le rouge se lisait comme
/// une faute ; un fond, lui, dépassait du texte à chaque retour à la ligne.
private let sky = Color(red: 0.02, green: 0.42, blue: 0.72)
private let skyLine = Color(red: 0.36, green: 0.72, blue: 0.96)

/// Une conversation plein écran, dès l'ouverture de l'onglet. Les répliques
/// dites défilent comme une messagerie. En bas, le doigt monte : la suivante
/// arrive. Il part à gauche : l'histoire suivante ; à droite : celle d'avant.
/// En haut, ou depuis le titre, il tire vers le bas : l'anneau fait un tour,
/// et la liste de toutes les histoires descend.
struct DialogueView: View {
    let model: DialogueViewModel

    /// L'histoire suit un peu le doigt qui part de côté.
    @State private var pull: CGFloat = 0
    @State private var isSideways = false
    @State private var meter = PullMeter()
    /// Où en est la discussion : au bout, le geste change de sens.
    @State private var edges = Edges()
    /// Une réplique vient d'arriver, l'écran y descend encore : un second coup
    /// de doigt compte déjà.
    @State private var isCatchingUp = false
    @State private var headerBottom: CGFloat = 0
    /// D'où entre l'histoire : de la droite, ou de la gauche quand on revient.
    @State private var entrance: Edge = .trailing
    @AppStorage("reel.readAloud") private var readAloud = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private static let pace = Animation.smooth(duration: 0.38)
    /// Où finit la dernière réplique, en part de l'écran entier : juste sous le
    /// milieu, là où l'on a l'habitude de regarder un champ de saisie. Les
    /// précédentes montent au-dessus, elle ne bouge pas.
    private static let eyeLine: CGFloat = 0.65
    private static let button: CGFloat = 54
    private static let spacing: CGFloat = 14

    var body: some View {
        let state = model.state

        GeometryReader { page in
            ZStack {
                // L'histoire entière glisse quand on en change ; dans une
                // histoire, le décor ne bouge pas.
                story(state, lift: Self.lift(page))
                    .id(state.id)
                    .transition(reduceMotion ? .opacity : .asymmetric(
                        insertion: .move(edge: entrance), removal: .move(edge: entrance.opposite)
                    ))
            }
            .frame(width: page.size.width, height: page.size.height)
        }
        .background(paper.ignoresSafeArea())
        .contentShape(.rect)
        .gesture(ReelPan(changed: dragged, ended: released) {
            meter.lifted = .now
            settle()
        })
        .accessibilityScrollAction { edge in
            switch edge {
            case .leading: move(.previous)
            case .trailing: move(.skip)
            default: break
            }
        }
        .accessibilityHidden(state.isStoryListOpen)
        // Hors du geste de l'écran : la liste défile sans tourner l'histoire.
        .overlay {
            if state.isStoryListOpen {
                Color.black.opacity(0.22).ignoresSafeArea()
                    .onTapGesture { withAnimation(Self.pace) { model.send(.closeStories) } }
                    .accessibilityHidden(true)
                    .transition(.opacity)
            }
        }
        .overlay {
            if state.isStoryListOpen {
                StoryList(state: state) { id in
                    entrance = .trailing
                    send(.openStory(id))
                } close: {
                    withAnimation(Self.pace) { model.send(.closeStories) }
                }
                // Un peu plus que sa hauteur : elle part de derrière l'heure.
                .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .offset(y: -140)))
            }
        }
        .foregroundStyle(pencil)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        // Le papier est clair, même la nuit : l'heure reste lisible.
        .toolbarColorScheme(.light, for: .navigationBar)
        .task { await SketchCache.shared.warm(Still.all) }
        .onAppear {
            model.send(.appear)
            if state.bubbles.count == 1 { read(state.bubbles.last) }
        }
        .onChange(of: state.bubbles.last?.id) { _, _ in read(model.state.bubbles.last) }
        .onDisappear { Speaker.shared.stop() }
        // Seulement quand elle s'ouvre : la refermer est un geste ordinaire.
        .sensoryFeedback(.impact, trigger: state.isStoryListOpen) { _, isOpen in isOpen }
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
    }

    // MARK: Les gestes

    /// Où la discussion est arrêtée. Une histoire qui s'ouvre est aux deux
    /// bouts, tant que ses répliques ne dépassent pas.
    private struct Edges: Equatable {
        var top = true
        var bottom = true
    }

    private func dragged(_ point: ReelPan.Point) {
        if meter.drag == nil {
            meter.drag = DialogueDrag(
                atTop: edges.top, atBottom: edges.bottom || isCatchingUp, onHeader: point.start.y < headerBottom
            )
            meter.began = .now
            meter.isOnHeader = point.start.y < headerBottom
            isCatchingUp = false
        }
        meter.drag?.move(
            x: point.translation.x, y: point.translation.y,
            after: Date.now.timeIntervalSince(meter.began), atTop: edges.top
        )
        guard let drag = meter.drag else { return }
        if meter.fill != drag.ring {
            meter.fill = drag.ring
            // L'anneau reste plein pendant que la liste descend ; le
            // doigt qui se lève le vide.
            if drag.isFull { openStories() }
        }
        if drag.isSideways == false, meter.isOnHeader { meter.tug = PullMeter.give(point.translation.y) }
        if drag.isSideways == true {
            if !isSideways { isSideways = true }
            pull = point.translation.x * 0.5
        }
    }

    private func released(_ point: ReelPan.Point) {
        meter.lifted = .now
        let outcome = meter.drag?.end(x: point.translation.x, y: point.translation.y, speedX: point.velocity.x, speedY: point.velocity.y)
        switch outcome {
        case .advance: move(.advance)
        case .skip: move(.skip)
        case .previous: move(.previous)
        case nil: settle()
        }
    }

    /// Un doigt qui a glissé n'a rien touché : posé sur une tournure puis parti
    /// de côté, il tournait l'histoire et ouvrait aussi la tournure. Le bouton
    /// parle juste avant ou juste après la fin du geste, d'où le délai.
    private func tapped(_ action: () -> Void) {
        guard meter.drag == nil, Date.now.timeIntervalSince(meter.lifted) > 0.3 else { return }
        action()
    }

    private func openPhrase(_ id: Int, of story: String) {
        tapped { model.send(.openPhrase(id, of: story)) }
    }

    private func openStories() {
        Speaker.shared.stop()
        withAnimation(Self.pace) { model.send(.openStories) }
    }

    private func settle() {
        meter.drag = nil
        isSideways = false
        withAnimation(Self.pace) {
            pull = 0
            meter.fill = 0
            meter.tug = 0
        }
    }

    private func move(_ action: DialogueViewModel.Action) {
        if case .advance = action { isCatchingUp = true }
        entrance = if case .previous = action { .leading } else { .trailing }
        settle()
        send(action)
    }

    private func send(_ action: DialogueViewModel.Action) {
        let story = model.state.id
        withAnimation(Self.pace) { model.send(action) }
        // Une autre histoire : sa discussion dira elle-même où elle en est.
        if model.state.id != story { edges = Edges() }
    }

    private func read(_ bubble: DialogueViewModel.Bubble?) {
        guard readAloud, let bubble, model.state.recap == nil else { return }
        Speaker.shared.say(bubble.text, in: .french)
    }

    // MARK: L'histoire

    /// Le vide entre la dernière réplique et les boutons, pour qu'elle finisse
    /// à `eyeLine` sur tous les écrans.
    private static func lift(_ page: GeometryProxy) -> CGFloat {
        let (top, bottom) = (page.safeAreaInsets.top, page.safeAreaInsets.bottom)
        let target = (page.size.height + top + bottom) * eyeLine - top
        return max(0, page.size.height - Theme.section - button - spacing - target)
    }

    private func story(_ state: DialogueViewModel.State, lift: CGFloat) -> some View {
        VStack(spacing: Self.spacing) {
            StoryHeader(state: state, meter: meter, openStories: openStories) { move(.advance) }
                .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY } action: { headerBottom = $0 }
            conversation(state, lift: lift)
            controls(state)
        }
        .padding(.horizontal, Theme.margin)
        .padding(.bottom, Theme.section)
        .offset(x: pull)
        .background { SketchView(.backdrop(state.motif)).ignoresSafeArea() }
    }

    /// Tout ce qui est dit, posé en bas comme une discussion. On remonte
    /// relire ; une réplique qui arrive ramène en bas.
    private func conversation(_ state: DialogueViewModel.State, lift: CGFloat) -> some View {
        GeometryReader { area in
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 0) {
                        bubbles(state).padding(.top, 28)
                        // Le vide qui tient la dernière réplique à hauteur des yeux.
                        Color.clear.frame(height: state.recap == nil ? lift : 12).id(Self.end)
                    }
                    .frame(maxWidth: .infinity, minHeight: area.size.height, alignment: .bottom)
                }
                .defaultScrollAnchor(.bottom)
                .scrollIndicators(.hidden)
                .scrollBounceBehavior(.always)
                // Le doigt parti de côté tourne l'histoire, il ne défile pas.
                .scrollDisabled(isSideways)
                .onScrollGeometryChange(for: Edges.self) { scroll in
                    let top = scroll.contentOffset.y + scroll.contentInsets.top
                    let left = scroll.contentSize.height + scroll.contentInsets.bottom - scroll.contentOffset.y - scroll.containerSize.height
                    return Edges(top: top < 8, bottom: left < 12)
                } action: { _, now in
                    edges = now
                }
                // En haut, la discussion descend avec le doigt : le titre suit.
                .onScrollGeometryChange(for: CGFloat.self) { max(0, -$0.contentOffset.y - $0.contentInsets.top) } action: { _, now in
                    meter.overscroll = now
                }
                .onScrollPhaseChange { _, phase in
                    // L'élan du doigt a pu couper la descente : on la finit.
                    guard phase == .idle, isCatchingUp else { return }
                    isCatchingUp = false
                    if !edges.bottom { withAnimation(Self.pace) { proxy.scrollTo(Self.end, anchor: .bottom) } }
                }
                .onChange(of: state.bubbles.count) { _, _ in withAnimation(Self.pace) { proxy.scrollTo(Self.end, anchor: .bottom) } }
                .onChange(of: state.recap == nil) { _, _ in withAnimation(Self.pace) { proxy.scrollTo(Self.end, anchor: .bottom) } }
                .onChange(of: state.showsGloss) { _, _ in
                    if edges.bottom { withAnimation(Self.pace) { proxy.scrollTo(Self.end, anchor: .bottom) } }
                }
            }
        }
        .mask {
            VStack(spacing: 0) {
                LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom).frame(height: 28)
                Color.black
            }
        }
        .modifier(Tugged(meter: meter))
        // Tirée vers le bas, elle ne passe pas sur les boutons.
        .mask {
            VStack(spacing: 0) {
                Color.black
                LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom).frame(height: 12)
            }
        }
    }

    private static let end = "dialogue.end"

    private func bubbles(_ state: DialogueViewModel.State) -> some View {
        VStack(spacing: 14) {
            ForEach(state.bubbles) { bubble in
                let isLast = bubble.id == state.bubbles.last?.id
                BubbleRow(bubble: bubble, isLast: isLast, showsGloss: state.showsGloss, listenLabel: state.listenLabel) {
                    openPhrase($0, of: state.id)
                } listen: {
                    tapped { Speaker.shared.say(bubble.text, in: .french, asked: true) }
                }
                .opacity(isLast ? 1 : 0.86)
                .transition(reduceMotion ? .opacity : .asymmetric(
                    insertion: .move(edge: .bottom).combined(with: .opacity), removal: .opacity
                ))
            }
            // Après la dernière, les tournures, à la suite de la discussion.
            if let recap = state.recap {
                recapCard(recap, state)
                    .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            }
        }
    }

    private func recapCard(_ phrases: [DialogueViewModel.PhraseState], _ state: DialogueViewModel.State) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(state.recapTitle).font(.headline).padding(.bottom, 6)
            PhraseRows(phrases: phrases, id: "dialogue.recap") { openPhrase($0, of: state.id) }
        }
        .padding(18)
        .background(paper.opacity(0.94), in: .rect(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(pencil.opacity(0.22)))
    }

    /// À la hauteur des boutons du reel, là où le pouce les trouve.
    private func controls(_ state: DialogueViewModel.State) -> some View {
        HStack(spacing: 34) {
            round("book", state.listLabel, "dialogue.list") { tapped { model.send(.openList) } }
            round(state.showsGloss ? "captions.bubble.fill" : "captions.bubble", state.glossLabel, "dialogue.gloss") { tapped { move(.toggleGloss) } }
        }
    }

    private func round(_ image: String, _ label: String, _ id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: image)
                .font(.title2)
                .foregroundStyle(pencil)
                .frame(width: Self.button, height: Self.button)
                .background(paper.opacity(0.85), in: .circle)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityIdentifier(id)
    }
}

/// Ce que le doigt fait à la page. À part, pour que seul ce qui bouge se
/// redessine : `fill` est l'anneau, de 0 à 1.
@MainActor
@Observable
private final class PullMeter {
    var fill = 0.0
    /// De combien la discussion, tirée au-delà de son début, est descendue.
    var overscroll: CGFloat = 0
    /// Tirée par le titre, la discussion ne défile pas : on la descend.
    var tug: CGFloat = 0
    @ObservationIgnored var isOnHeader = false
    /// Le geste en cours. Personne ne l'observe : il change à chaque point.
    @ObservationIgnored var drag: DialogueDrag?
    @ObservationIgnored var began = Date.distantPast
    /// Quand le dernier geste s'est levé.
    @ObservationIgnored var lifted = Date.distantPast

    /// La résistance d'un défilement au-delà du bord : les deux gestes ont la
    /// même main.
    static func give(_ y: CGFloat) -> CGFloat {
        let height: CGFloat = 600
        return y <= 0 ? 0 : (1 - 1 / (y * 0.55 / height + 1)) * height
    }
}

private struct Tugged: ViewModifier {
    let meter: PullMeter
    func body(content: Content) -> some View { content.offset(y: meter.tug) }
}

/// Le titre et ses traits. Quand on tire, ils descendent avec la discussion, et
/// l'anneau paraît au-dessus, à même le décor : un tour, et la liste descend.
private struct StoryHeader: View {
    let state: DialogueViewModel.State
    let meter: PullMeter
    let openStories: () -> Void
    let advance: () -> Void

    var body: some View {
        let shown = min(1, meter.fill * 40)
        let moved = meter.overscroll + meter.tug

        VStack(alignment: .leading, spacing: 10) {
            progress
            VStack(alignment: .leading, spacing: 2) {
                Text(state.storyTitle).font(.system(.title3, design: .serif).weight(.bold))
                    // Tout s'ouvre d'un geste ; VoiceOver a ses actions.
                    .accessibilityAction(named: state.nextLineLabel, advance)
                    .accessibilityAction(named: state.storiesLabel, openStories)
                if state.showsGloss { Text(state.storyGloss).font(.subheadline).opacity(0.7) }
            }
            .padding(.horizontal, 12).padding(.vertical, 8)
            .background(paper.opacity(0.85), in: .rect(cornerRadius: 14))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .offset(y: moved)
        .overlay(alignment: .top) {
            Circle().stroke(pencil.opacity(0.3), lineWidth: 3)
                .overlay {
                    Circle().trim(from: 0, to: meter.fill)
                        .stroke(pencil, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                }
                .frame(width: 28, height: 28)
                // Il paraît dès le premier mouvement : au-dessus des traits, tant
                // qu'ils ne sont pas assez descendus pour lui laisser la place.
                .offset(y: min(0, moved - 36))
                .opacity(shown)
                .accessibilityHidden(true)
        }
        .contentShape(.rect)
    }

    /// Un trait par réplique, comme une story : on sait où l'on en est.
    private var progress: some View {
        HStack(spacing: 4) {
            ForEach(0..<state.lineCount, id: \.self) { index in
                Capsule().fill(pencil.opacity(index < state.bubbles.count ? 0.75 : 0.18)).frame(height: 4)
            }
        }
        .accessibilityHidden(true)
    }
}

/// Le doigt sur tout l'écran, en même temps que le défilement. Celui de SwiftUI
/// se fait couper dès que la discussion défile ; celui-ci va au bout.
private struct ReelPan: UIGestureRecognizerRepresentable {
    struct Point {
        /// Où le doigt s'est posé, dans l'écran.
        let start: CGPoint
        let translation: CGPoint
        let velocity: CGPoint
    }

    let changed: (Point) -> Void
    let ended: (Point) -> Void
    let cancelled: () -> Void

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.maximumNumberOfTouches = 1
        pan.delegate = context.coordinator
        return pan
    }

    func handleUIGestureRecognizerAction(_ pan: UIPanGestureRecognizer, context: Context) {
        let place = pan.location(in: nil)
        let translation = pan.translation(in: nil)
        let point = Point(
            start: CGPoint(x: place.x - translation.x, y: place.y - translation.y),
            translation: translation, velocity: pan.velocity(in: nil)
        )
        switch pan.state {
        case .began, .changed: changed(point)
        case .ended: ended(point)
        case .cancelled, .failed: cancelled()
        default: break
        }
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
    let listen: () -> Void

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
                            Button(action: listen) {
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

/// Toutes les histoires, tirées du haut comme un store. La même carte que la
/// feuille des tournures : détachée des bords, bien ronde, une petite barre.
/// La barre est en bas, et la remonte.
private struct StoryList: View {
    let state: DialogueViewModel.State
    let open: (Int) -> Void
    let close: () -> Void

    @State private var lift: CGFloat = 0
    @GestureState private var isLifting = false

    var body: some View {
        VStack(spacing: 0) {
            Text(state.storiesLabel).font(.title3.weight(.bold))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Theme.margin).padding(.top, 24).padding(.bottom, 10)
                .accessibilityAddTraits(.isHeader)
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(state.stories) { row($0) }
                    }
                    .padding(.horizontal, Theme.margin)
                }
                // Elle s'ouvre sur l'histoire qu'on lit.
                .onAppear { proxy.scrollTo(state.stories.first(where: \.isCurrent)?.id, anchor: .center) }
            }
            handle
        }
        .background(paper)
        .clipShape(.rect(cornerRadius: 38, style: .continuous))
        .padding(8)
        .offset(y: lift)
        .onChange(of: isLifting) { _, lifting in
            if !lifting, lift != 0 { withAnimation(.smooth(duration: 0.3)) { lift = 0 } }
        }
        .accessibilityAction(.escape, close)
    }

    private func row(_ story: DialogueViewModel.StoryRow) -> some View {
        Button { open(story.id) } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(story.title).font(.system(.title3, design: .serif).weight(.semibold))
                    Text(story.gloss).font(.subheadline).opacity(0.75)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 8)
                if story.isCurrent { Image(systemName: "checkmark").font(.footnote.weight(.bold)).foregroundStyle(sky) }
            }
            .padding(.vertical, 10)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottom) { Divider().overlay(pencil.opacity(0.2)) }
        .accessibilityAddTraits(story.isCurrent ? .isSelected : [])
        .accessibilityIdentifier("dialogue.story.\(story.id)")
        .id(story.id)
    }

    /// Large sous le doigt, fine à l'œil. On la pousse vers le haut ; la
    /// toucher referme aussi.
    private var handle: some View {
        Button(action: close) {
            Capsule().fill(pencil.opacity(0.3)).frame(width: 58, height: 4)
                // Aux mesures de la feuille des tournures : contre le bord.
                .padding(.bottom, 6)
                .frame(maxWidth: .infinity).frame(height: 40, alignment: .bottom)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        // Mesuré sur l'écran : la barre bouge avec le doigt.
        .highPriorityGesture(
            DragGesture(minimumDistance: 6, coordinateSpace: .global)
                .updating($isLifting) { _, lifting, _ in lifting = true }
                .onChanged { lift = min(0, $0.translation.height) }
                .onEnded { if $0.predictedEndTranslation.height < -120 { close() } }
        )
        .accessibilityLabel(state.closeLabel)
        .accessibilityIdentifier("dialogue.stories.close")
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
