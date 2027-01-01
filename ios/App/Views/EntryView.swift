import ReindooCore
import SwiftUI
import UIKit

struct EntryView: View {
    let model: EntryViewModel
    /// Revenir à la page d'avant ; nil dans une feuille, qui se ferme vers le bas.
    var back: (() -> Void)?
    @State private var notice: String?
    /// Où en est le glissement entre les pages.
    @State private var pager = Pager()

    var body: some View {
        let state = model.state

        ScrollView {
            // Entre deux cartes, peu d'air : elles se lisent comme une liste.
            VStack(alignment: .leading, spacing: 14) {
                switch state.status {
                case .found: found(state)
                case .notFound: notFound(state).padding(.horizontal, Theme.margin)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, Theme.gap)
        }
        .background(Color(.systemGroupedBackground))
        .gesture(PagePan(canMove: canMove, hasPrevious: { tabIndex > 0 }, began: dragBegan, changed: dragged, ended: released))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // Le cerveau, à côté du cœur : seulement pour un mot qui a une histoire.
            if state.status == .found, state.memo != nil {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { model.send(.showMemo) } label: {
                        Image(systemName: "brain")
                    }
                    .accessibilityLabel(state.memoLabel)
                    .accessibilityIdentifier("entry.memo")
                }
            }
            if state.status == .found {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        model.send(.like)
                        notice = model.state.isLiked ? model.state.likedNotice : model.state.unlikedNotice
                    } label: {
                        Image(systemName: state.isLiked ? "heart.fill" : "heart")
                            .foregroundStyle(state.isLiked ? Color(red: 1, green: 0.36, blue: 0.42) : Color.primary)
                            .symbolEffect(.bounce, value: state.isLiked)
                            .contentTransition(.symbolEffect(.replace))
                    }
                    .accessibilityLabel(state.likeLabel)
                    .accessibilityAddTraits(state.isLiked ? .isSelected : [])
                    .accessibilityIdentifier("entry.like")
                    .sensoryFeedback(.impact(weight: .medium), trigger: state.isLiked)
                }
            }
        }
        .likeNotice($notice)
        // Sur un fond à part : deux feuilles sur la même vue se gênent.
        .background {
            Color.clear.sheet(isPresented: Binding(
                get: { model.state.editor != nil },
                set: { if !$0 { model.send(.closeEditor) } }
            )) {
                editorSheet
            }
        }
        .onDisappear { Speaker.shared.stop() }
        .sheet(isPresented: Binding(
            get: { model.state.isMemoShown },
            set: { if !$0 { model.send(.hideMemo) } }
        )) {
            if let memo = model.state.memo {
                MemoView(memo: memo, closeLabel: model.state.closeLabel) { model.send(.hideMemo) }
            }
        }
    }

    @ViewBuilder private var editorSheet: some View {
        if let editor = model.state.editor {
            SentenceEditorSheet(
                editor: editor, write: { model.send(.writeSentence($0)) },
                save: { model.send(.saveSentence) }, close: { model.send(.closeEditor) }
            )
        }
    }

    // MARK: Glisser

    private var tabIndex: Int { model.state.pages.firstIndex { $0.language == model.state.tab } ?? 0 }

    private func canMove(_ step: Int) -> Bool {
        model.state.pages.indices.contains(tabIndex + step) || (step < 0 && returnsByHand)
    }

    /// iOS 26 revient de partout, et la page suit le doigt. Avant lui, le
    /// système ne part que du bord : la vue revient elle-même, doigt levé.
    private var returnsByHand: Bool {
        if #available(iOS 26.0, *) { return false }
        return back != nil && tabIndex == 0
    }

    private func dragBegan() {
        pager.isMoving = true
        pager.start = tabIndex
        pager.travel = 0
    }

    private func dragged(_ x: CGFloat) {
        pager.travel = x
        guard pager.width > 0 else { return }
        let last = CGFloat(max(model.state.pages.count - 1, 0))
        pager.position = min(max(CGFloat(pager.start) - x / pager.width, 0), last)
    }

    /// Un geste vif suffit ; un geste lent doit passer la moitié. Une page à la fois.
    private func released(_ velocity: CGFloat?) {
        let pages = model.state.pages
        var target = tabIndex
        if let velocity {
            let at = pager.position
            let aim = velocity < -300 ? at.rounded(.down) + 1 : velocity > 300 ? at.rounded(.up) - 1 : at.rounded()
            target = min(max(Int(aim), pager.start - 1), pager.start + 1)
        }
        target = min(max(target, 0), max(pages.count - 1, 0))
        withAnimation(.snappy) { pager.position = CGFloat(target) }
        // Le doigt reparti vers la gauche a changé d'avis.
        if let velocity, returnsByHand, target == 0, pager.travel > 0,
           velocity > 300 || (velocity > -300 && pager.travel > pager.width / 3) {
            back?()
        }
        if pages.indices.contains(target), pages[target].language != model.state.tab {
            model.send(.showTab(pages[target].language))
        }
        // Le bouton sous le doigt reçoit son toucher au même instant.
        Task {
            try? await Task.sleep(for: .milliseconds(50))
            pager.isMoving = false
        }
    }

    /// Un glissement parti d'un bouton ne l'enfonce pas.
    private func tap(_ action: EntryViewModel.Action) {
        guard !pager.isMoving else { return }
        model.send(action)
    }

    // MARK: Trouvé

    @ViewBuilder
    private func found(_ state: EntryViewModel.State) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center, spacing: Theme.gap) {
                Text(state.word)
                    .font(Theme.headword())
                    .textSelection(.enabled)
                Spacer(minLength: 0)
                // Toucher le haut-parleur, c'est demander : la voix passe outre
                // le bouton silencieux, comme dans le reel.
                Button {
                    Speaker.shared.say(state.word, in: state.language, asked: true)
                } label: {
                    Image(systemName: "speaker.wave.2.fill")
                        .font(.title3)
                        .frame(width: 44, height: 44)
                        .background(.tint.opacity(0.12), in: .circle)
                }
                .accessibilityLabel(state.listenLabel)
                .accessibilityIdentifier("entry.listen")
            }
            if !state.ipa.isEmpty {
                Text(state.ipa)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            if let hanViet = state.hanViet {
                Text(hanViet)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            if let traditional = state.traditional {
                Text(traditional)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            sentenceLine(state)
            LanguageTabs(pages: state.pages, selected: state.tab, pager: pager) { language in
                model.send(.showTab(language))
            }
            .padding(.top, 8)
        }
        .padding(.horizontal, Theme.margin)

        // Les pages glissent sous le doigt, où qu'il se pose sur l'écran.
        PageStrip(pager: pager) {
            ForEach(state.pages) { page in
                VStack(alignment: .leading, spacing: 14) { meanings(page, state) }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, Theme.margin)
                    // L'autre page est hors de l'écran : VoiceOver ne la lit pas.
                    .accessibilityHidden(page.language != state.tab)
            }
        }
        .onChange(of: state.pages.firstIndex { $0.language == state.tab } ?? 0, initial: true) { old, new in
            guard pager.position != CGFloat(new) else { return }
            withAnimation(old == new ? nil : .snappy) { pager.position = CGFloat(new) }
        }
        .sensoryFeedback(.selection, trigger: state.tab)

        // Ce qui ne dépend pas de la langue où on lit.
        VStack(alignment: .leading, spacing: 14) {
            if let label = state.addSentenceLabel {
                Button { tap(.editSentence) } label: {
                    Label(label, systemImage: "text.quote")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(minHeight: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("entry.addSentence")
            }

            if let conjugation = state.conjugation {
                ConjugationCard(conjugation: conjugation) { tap(.toggleConjugation) }
            }

            if !state.derived.isEmpty {
                WordChips(title: state.derivedTitle, words: state.derived) { tap(.open($0)) }
            }

            if let wiki = state.wiki, let url = URL(string: wiki) {
                Link(destination: url) {
                    Label("Wiktionary", systemImage: "arrow.up.right")
                        .font(.footnote)
                }
                .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, Theme.margin)
    }

    /// La phrase où l'on a vu le mot : trois lignes, et le reste d'un toucher.
    @ViewBuilder
    private func sentenceLine(_ state: EntryViewModel.State) -> some View {
        if let sentence = state.sentence {
            Button { tap(.editSentence) } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(SentenceStyle.text(sentence))
                        .font(Theme.entryBody.italic())
                        .lineLimit(3)
                    Text(sentence.date)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .padding(.top, 6)
            .accessibilityHint(state.editSentenceLabel)
            .accessibilityIdentifier("entry.sentence")
        }
    }

    /// Une page : le mot lu dans une seule langue.
    @ViewBuilder
    private func meanings(_ page: EntryViewModel.Page, _ state: EntryViewModel.State) -> some View {
        Text(page.translated)
            .font(.title2.weight(.medium))
            .foregroundStyle(.tint)
            .padding(.bottom, 6)

        if state.matchedNote != nil || !state.alsoFrom.isEmpty {
            VStack(alignment: .leading, spacing: Theme.gap) {
                if let note = state.matchedNote {
                    Label(note, systemImage: "arrow.turn.down.right")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                // « formons » : nous formons, Indicatif présent ; formons, Impératif.
                if !state.readings.isEmpty {
                    ReadingList(readings: state.readings)
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 18))
                        .accessibilityIdentifier("entry.readings")
                }
                if !state.alsoFrom.isEmpty {
                    WordChips(title: state.alsoFromTitle, words: state.alsoFrom) { tap(.open($0)) }
                }
            }
        }

        // Le même mot dans une autre langue : une ligne, au-dessus des sens.
        ForEach(state.elsewhere, id: \.language) { other in
            Button { tap(.openElsewhere(other.language)) } label: {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(other.title)
                        .foregroundStyle(.secondary)
                    Text(other.word)
                        .fontWeight(.semibold)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(.footnote)
                        .foregroundStyle(.tertiary)
                }
                .font(.subheadline)
                .frame(minHeight: 44)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("entry.elsewhere")
        }

        // Une catégorie, une carte : les sens s'y suivent, numérotés, sous un
        // trait fin. La catégorie reste sur le fond.
        ForEach(page.senseGroups, id: \.id) { group in
            VStack(alignment: .leading, spacing: 8) {
                if let category = group.category {
                    Text(category)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                        .padding(.leading, 4)
                        .accessibilityAddTraits(.isHeader)
                }
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(group.shown.enumerated()), id: \.element) { offset, index in
                        if offset > 0 { Divider().padding(.vertical, 14) }
                        SenseRow(sense: page.senses[index], numbered: page.senses.count > 1) { tap(.open($0)) }
                    }
                    if let more = group.moreLabel {
                        Divider().padding(.vertical, 12)
                        Button { tap(.showAllSenses(group.id)) } label: {
                            Label(more, systemImage: "chevron.down")
                                .font(.subheadline.weight(.semibold))
                        }
                        .accessibilityIdentifier("entry.senses.more")
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 18))
            }
        }

        // Le sens d'abord, la grammaire ensuite. « went » ne dit que « quá khứ
        // của go » : le mot de base vient avec son sens, et se touche pour s'ouvrir.
        if !page.roots.isEmpty {
            RootsCard(title: state.rootsTitle, roots: page.roots) { tap(.open($0)) }
                .accessibilityIdentifier("entry.roots")
        }
        // « suis » ouvert sur « être » : suivre aussi, avec ses lectures.
        if !page.alsoForms.isEmpty {
            RootsCard(title: state.alsoFormsTitle, roots: page.alsoForms) { tap(.open($0)) }
                .accessibilityIdentifier("entry.alsoForms")
        }
    }

    // MARK: Introuvable

    @ViewBuilder
    private func notFound(_ state: EntryViewModel.State) -> some View {
        VStack(alignment: .leading, spacing: Theme.gap) {
            Text(state.title)
                .font(.title2.weight(.semibold))
            if let hint = state.hint {
                Text(hint)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.top, Theme.section)

        ForEach(state.elsewhere, id: \.language) { other in
            VStack(alignment: .leading, spacing: 0) {
                Text(other.title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                WordRow(word: other.word, detail: other.translated) { tap(.openElsewhere(other.language)) }
            }
        }

        VStack(spacing: 0) {
            ForEach(state.suggestions, id: \.self) { word in
                WordRow(word: word) { tap(.open(word)) }
                Divider()
            }
        }
    }
}

/// Le glissement entre les pages, image par image. À part de la vue : seuls
/// les onglets et la bande se redessinent sous le doigt, pas les sens.
@MainActor
@Observable
private final class Pager {
    /// 0 : la première page ; 0,5 : à mi-chemin de la deuxième.
    var position: CGFloat = 0
    @ObservationIgnored var width: CGFloat = 0
    /// Le doigt glisse, ou vient de se lever.
    @ObservationIgnored var isMoving = false
    /// La page d'où le doigt est parti.
    @ObservationIgnored var start = 0
    /// Le chemin du doigt depuis, en points.
    @ObservationIgnored var travel: CGFloat = 0
}

private struct PageStrip<Pages: View>: View {
    let pager: Pager
    @ViewBuilder let pages: Pages

    var body: some View {
        StripLayout(position: pager.position) { pages }
            .clipped()
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { pager.width = $0 }
    }
}

/// Les pages côte à côte, chacune large comme l'écran. Entre deux pages, une
/// hauteur entre les deux : rien ne saute.
private struct StripLayout: Layout {
    var position: CGFloat

    var animatableData: CGFloat {
        get { position }
        set { position = newValue }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.replacingUnspecifiedDimensions().width
        guard !subviews.isEmpty else { return CGSize(width: width, height: 0) }
        let at = min(max(position, 0), CGFloat(subviews.count - 1))
        let left = Int(at)
        let right = min(left + 1, subviews.count - 1)
        let page = ProposedViewSize(width: width, height: nil)
        let from = subviews[left].sizeThatFits(page).height
        let to = subviews[right].sizeThatFits(page).height
        return CGSize(width: width, height: from + (to - from) * (at - CGFloat(left)))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (index, page) in subviews.enumerated() {
            page.place(
                at: CGPoint(x: bounds.minX + (CGFloat(index) - position) * bounds.width, y: bounds.minY),
                anchor: .topLeading, proposal: ProposedViewSize(width: bounds.width, height: nil)
            )
        }
    }
}

/// Le doigt de côté, partout sur l'écran. Il ne prend la main que s'il y a une
/// page de ce côté : sur la première, glisser vers la droite est le retour.
private struct PagePan: UIGestureRecognizerRepresentable {
    /// +1 : la page suivante ; -1 : la précédente.
    let canMove: (Int) -> Bool
    let hasPrevious: () -> Bool
    let began: () -> Void
    let changed: (CGFloat) -> Void
    /// La vitesse, en points par seconde ; nil : le geste est interrompu.
    let ended: (CGFloat?) -> Void

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var canMove: (Int) -> Bool
        var hasPrevious: () -> Bool
        init(canMove: @escaping (Int) -> Bool, hasPrevious: @escaping () -> Bool) {
            self.canMove = canMove
            self.hasPrevious = hasPrevious
        }

        func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
            guard let pan = recognizer as? UIPanGestureRecognizer else { return false }
            let velocity = pan.velocity(in: nil)
            return abs(velocity.x) > abs(velocity.y) && canMove(velocity.x < 0 ? 1 : -1)
        }

        /// Avec les boutons, oui ; avec un autre glissement, un seul gagne.
        func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            !(other is UIPanGestureRecognizer || isReturn(other, from: recognizer))
        }

        /// Le retour du système attend : une page à gauche passe avant lui.
        /// Sur la première, le bord de l'écran lui reste.
        func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool {
            if other is UIScreenEdgePanGestureRecognizer { return hasPrevious() }
            return (other is UIPanGestureRecognizer && !(other.view is UIScrollView)) || isReturn(other, from: recognizer)
        }

        /// Le retour d'iOS 26, qui part de tout l'écran. Rien ne dit que c'est
        /// un `UIPanGestureRecognizer` : on le reconnaît à son contrôleur.
        private func isReturn(_ other: UIGestureRecognizer, from recognizer: UIGestureRecognizer) -> Bool {
            #if compiler(>=6.2)
            if #available(iOS 26.0, *) {
                var responder: UIResponder? = recognizer.view
                while let current = responder {
                    if let navigation = current as? UINavigationController {
                        return navigation.interactiveContentPopGestureRecognizer === other
                    }
                    responder = current.next
                }
            }
            #endif
            return false
        }
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator(canMove: canMove, hasPrevious: hasPrevious) }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.maximumNumberOfTouches = 1
        pan.delegate = context.coordinator
        return pan
    }

    func updateUIGestureRecognizer(_ pan: UIPanGestureRecognizer, context: Context) {
        context.coordinator.canMove = canMove
        context.coordinator.hasPrevious = hasPrevious
    }

    func handleUIGestureRecognizerAction(_ pan: UIPanGestureRecognizer, context: Context) {
        switch pan.state {
        case .began:
            // La page part de là où elle est, sans rattraper les premiers points.
            pan.setTranslation(.zero, in: nil)
            began()
        case .changed: changed(pan.translation(in: nil).x)
        case .ended: ended(pan.velocity(in: nil).x)
        case .cancelled, .failed: ended(nil)
        default: break
        }
    }
}

/// Les langues où le mot se lit, sur une ligne : « VI  FR ». Une goutte de
/// verre rouge couvre celle qu'on lit, et suit le doigt d'une page à l'autre.
/// Une seule langue, un seul onglet.
private struct LanguageTabs: View {
    let pages: [EntryViewModel.Page]
    let selected: Language?
    let pager: Pager
    let show: (Language) -> Void
    private static let size = CGSize(width: 68, height: 36)

    var body: some View {
        let at = min(max(pager.position, 0), CGFloat(max(pages.count - 1, 0))) * Self.size.width
        ZStack(alignment: .leading) {
            labels.foregroundStyle(.secondary)
            Color.clear
                .frame(width: Self.size.width, height: Self.size.height)
                .modifier(GlassDrop())
                .offset(x: at)
            // Les mêmes codes en blanc, visibles sous la goutte seulement : la
            // couleur change là où elle passe.
            labels.foregroundStyle(.white)
                .mask(alignment: .leading) {
                    Capsule().frame(width: Self.size.width, height: Self.size.height).offset(x: at)
                }
        }
        .accessibilityHidden(true)
        .overlay {
            HStack(spacing: 0) {
                ForEach(pages) { page in
                    Button { show(page.language) } label: {
                        Color.clear.contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(page.name)
                    .accessibilityAddTraits(page.language == selected ? .isSelected : [])
                    .accessibilityIdentifier("entry.tab.\(page.language.rawValue)")
                }
            }
            // 44 points sous le doigt, 36 à l'œil.
            .padding(.vertical, -4)
        }
        .background(Color(.tertiarySystemFill), in: .capsule)
        .padding(.vertical, 4)
    }

    private var labels: some View {
        HStack(spacing: 0) {
            ForEach(pages) { page in
                Text(page.tag)
                    .font(.subheadline.weight(.bold).monospaced())
                    .frame(width: Self.size.width, height: Self.size.height)
            }
        }
    }
}

/// Le verre d'iOS 26, teinté ; avant lui, une capsule pleine.
private struct GlassDrop: ViewModifier {
    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular.tint(Theme.accent), in: .capsule)
        } else {
            content.background(.tint, in: .capsule)
        }
        #else
        content.background(.tint, in: .capsule)
        #endif
    }
}

/// Un sens dans sa carte : le numéro à gauche, la glose en gras, puis les
/// exemples, plus petits, en retrait. Ce qu'on cherche se lit d'abord ; le
/// reste attend qu'on le veuille.
private struct SenseRow: View {
    let sense: EntryViewModel.SenseState
    let numbered: Bool
    let open: (String) -> Void

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            if numbered {
                Text("\(sense.number)")
                    .font(.footnote.weight(.bold).monospacedDigit())
                    .foregroundStyle(.tint)
                    .frame(minWidth: 22, minHeight: 22)
                    .background(.tint.opacity(0.12), in: .circle)
            }
            content
        }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(sense.explain)
                .font(.headline)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
            if !sense.examples.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(sense.examples, id: \.sourceSentence) { example in
                        VStack(alignment: .leading, spacing: 3) {
                            Text(example.sourceSentence)
                                .font(.system(.callout, design: .serif).weight(.medium))
                            // La lecture va sous la phrase chinoise, qu'elle
                            // soit l'exemple ou sa traduction.
                            if let pinyin = example.pinyin, !example.pinyinReadsTranslation {
                                Text(pinyin)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            // Pas encore traduite dans cette langue : la phrase reste seule.
                            if !example.targetTranslation.isEmpty {
                                Text(example.targetTranslation)
                                    .font(.callout)
                                    .foregroundStyle(.secondary)
                            }
                            if let pinyin = example.pinyin, example.pinyinReadsTranslation {
                                Text(pinyin)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                        .padding(.leading, 10)
                        .overlay(alignment: .leading) {
                            Rectangle().fill(.tint.opacity(0.35)).frame(width: 2)
                        }
                    }
                }
            }
            if let note = sense.note {
                Label {
                    Text(note).fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: "lightbulb.fill").foregroundStyle(.yellow)
                }
                .font(.callout)
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.yellow.opacity(0.12), in: .rect(cornerRadius: 12))
                .textSelection(.enabled)
            }
            if !sense.synonyms.isEmpty {
                WordChips(title: sense.synonymsTitle, words: sense.synonyms, open: open)
            }
            if !sense.antonyms.isEmpty {
                WordChips(title: sense.antonymsTitle, words: sense.antonyms, open: open)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Des mots de base : chacun son sens, et ce que la forme y est.
private struct RootsCard: View {
    let title: String
    let roots: [EntryViewModel.Root]
    let open: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
            VStack(spacing: 0) {
                ForEach(roots, id: \.word) { root in
                    VStack(alignment: .leading, spacing: 8) {
                        WordRow(word: root.word, meanings: root.meanings) { open(root.word) }
                        if !root.readings.isEmpty { ReadingList(readings: root.readings) }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    if root.word != roots.last?.word { Divider().padding(.leading, 16) }
                }
            }
            .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 18))
        }
    }
}

/// Ce qu'une forme est dans un verbe : la forme conjuguée à gauche, son
/// temps à droite, comme le tableau inversé de Dictionary.app.
private struct ReadingList: View {
    let readings: [EntryViewModel.Reading]

    var body: some View {
        Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 16, verticalSpacing: 6) {
            ForEach(readings, id: \.self) { reading in
                GridRow {
                    Text(reading.text)
                        .font(.system(.body, design: .serif).weight(.semibold))
                    Text(reading.tense)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .textSelection(.enabled)
    }
}

/// Le tableau d'un verbe. Replié, il montre le présent et les temps où la
/// forme cherchée paraît, surlignée ; un bouton déplie le reste.
private struct ConjugationCard: View {
    let conjugation: EntryViewModel.ConjugationState
    let toggle: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(conjugation.title)
                .font(.title3.weight(.bold))
                .accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(conjugation.verb)
                        .font(.system(.title2, design: .serif).weight(.semibold).italic())
                    Text(conjugation.detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                if let note = conjugation.note {
                    Text(note)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 12, verticalSpacing: 4) {
                    ForEach(conjugation.nonfinite, id: \.label) { line in
                        GridRow {
                            Text(line.label)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Text(line.text)
                                .font(.system(.body, design: .serif))
                                .padding(.horizontal, 6)
                                .background(Theme.accent.opacity(line.isHighlighted ? 0.18 : 0), in: .rect(cornerRadius: 6))
                        }
                    }
                }
                ForEach(conjugation.moods, id: \.title) { mood in
                    Divider()
                    Text(mood.title)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.tint)
                        .textCase(.uppercase)
                    // Deux colonnes : un temps se lit d'un coup d'œil, et le tableau tient moitié moins haut.
                    LazyVGrid(columns: [GridItem(.flexible(), alignment: .topLeading), GridItem(.flexible(), alignment: .topLeading)], alignment: .leading, spacing: 14) {
                        ForEach(mood.tenses, id: \.title) { tense in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(tense.title)
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                ForEach(Array(tense.rows.enumerated()), id: \.offset) { _, row in
                                    Text(row.text)
                                        .font(.system(.callout, design: .serif))
                                        .foregroundStyle(row.isMissing ? .tertiary : .primary)
                                        .padding(.horizontal, 4)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(Theme.accent.opacity(row.isHighlighted ? 0.18 : 0), in: .rect(cornerRadius: 6))
                                }
                            }
                        }
                    }
                }
                Button(action: toggle) {
                    Label(conjugation.toggleLabel, systemImage: conjugation.isExpanded ? "chevron.up" : "chevron.down")
                        .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
                .accessibilityIdentifier("entry.conjugation.toggle")
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 18))
            .textSelection(.enabled)
        }
        .padding(.top, Theme.gap)
        .accessibilityIdentifier("entry.conjugation")
    }
}

/// Des renvois vers d'autres mots, qui passent à la ligne quand il le faut.
struct WordChips: View {
    let title: String
    let words: [String]
    let open: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
            FlowLayout(spacing: 8) {
                ForEach(words, id: \.self) { word in
                    Button(word) { open(word) }
                        .font(.system(.subheadline, design: .serif))
                        .buttonStyle(.bordered)
                        .buttonBorderShape(.capsule)
                        .tint(.primary)
                        .frame(minHeight: 44)
                }
            }
        }
    }
}

/// Aligne ses enfants de gauche à droite et passe à la ligne.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(subviews, width: proposal.width ?? .infinity).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let arrangement = arrange(subviews, width: bounds.width)
        for (subview, origin) in zip(subviews, arrangement.origins) {
            subview.place(
                at: CGPoint(x: bounds.minX + origin.x, y: bounds.minY + origin.y),
                proposal: ProposedViewSize(width: bounds.width, height: nil)
            )
        }
    }

    private func arrange(_ subviews: Subviews, width: CGFloat) -> (size: CGSize, origins: [CGPoint]) {
        var origins: [CGPoint] = []
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, widest: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(ProposedViewSize(width: width, height: nil))
            if x > 0, x + size.width > width {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            origins.append(CGPoint(x: x, y: y))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            widest = max(widest, x - spacing)
        }
        return (CGSize(width: widest, height: y + rowHeight), origins)
    }
}
