import Foundation
import Observation

/// L'onglet des conversations : il s'ouvre sur une histoire, pas sur une liste.
/// Vers le haut, la réplique suivante, et après la dernière les tournures
/// rencontrées ; vers le bas, la réplique d'avant. On ne change d'histoire que
/// de côté : à gauche la suivante, à droite celle qu'on vient de quitter, là où
/// on l'avait laissée. Tirer longtemps vers le bas ouvre la liste de toutes.
@MainActor
@Observable
public final class DialogueViewModel: Introspectable {
    public struct State: Codable, Equatable, Sendable {
        public var title = ""
        /// L'histoire à l'écran.
        public var id = ""
        public var storyTitle = ""
        public var storyGloss = ""
        public var motif: Motif = .garden
        /// Les répliques déjà dites, la dernière en bas.
        public var bubbles: [Bubble] = []
        public var lineCount = 0
        /// Les tournures de l'histoire, une fois la dernière réplique lue.
        public var recap: [PhraseState]?
        /// Toutes les tournures de l'histoire, pour les revoir sans la relire.
        public var phrases: [PhraseState] = []
        /// Leur liste est ouverte par-dessus l'histoire.
        public var isListOpen = false
        public var listLabel = ""
        /// Celle qu'on a touchée, ouverte par-dessus l'histoire.
        public var phrase: PhraseState?
        /// La traduction sous chaque réplique.
        public var showsGloss = true
        public var glossLabel = ""
        /// La liste de toutes les histoires est tirée par-dessus l'écran.
        public var isStoryListOpen = false
        public var stories: [StoryRow] = []
        public var storiesLabel = ""
        public var listenLabel = ""
        public var closeLabel = ""
        public var recapTitle = ""
        public var exampleTitle = ""
        /// Le geste à faire, dit en bas de l'écran.
        public var hint = ""
    }

    /// Une histoire dans la liste de toutes.
    public struct StoryRow: Codable, Equatable, Sendable, Identifiable {
        public var id: Int
        public var title: String
        public var gloss: String
        /// Celle qui est à l'écran.
        public var isCurrent: Bool
    }

    public struct Bubble: Codable, Equatable, Sendable, Identifiable {
        public var id: String
        public var species: String
        /// Le premier personnage parle à gauche, le second à droite.
        public var isLeading: Bool
        public var text: String
        public var gloss: String
        public var segments: [Segment]
    }

    /// Un morceau de réplique. `phrase` : l'indice de la tournure qu'il porte.
    public struct Segment: Codable, Equatable, Sendable {
        public var text: String
        public var phrase: Int?
    }

    public struct PhraseState: Codable, Equatable, Sendable, Identifiable {
        public var id: Int
        public var text: String
        public var vietnamese: String
        public var english: String
        public var register: String?
        public var note: String?
        public var example: String
        public var exampleGloss: String
    }

    public enum Action: Sendable {
        case appear
        /// Réplique suivante, puis tournures. Là, on s'arrête.
        case advance
        /// Un pas en arrière, jusqu'à la première réplique.
        case rewind
        /// L'histoire suivante, tout de suite.
        case skip
        /// L'histoire qu'on vient de quitter, à la réplique où l'on en était.
        case previous
        case openStories
        case closeStories
        /// Une histoire choisie dans la liste, qui se referme.
        case openStory(Int)
        /// Les tournures de l'histoire, tout de suite. La place ne bouge pas.
        case openList
        case closeList
        case openPhrase(Int)
        /// Rend la liste, si c'est d'elle qu'on venait.
        case closePhrase
        case toggleGloss
    }

    /// L'histoire où l'on en est. On y revient au lancement suivant.
    static let storySetting = "dialogue.story"
    static let glossSetting = "dialogue.gloss"

    public private(set) var state = State()

    private let stories: [Dialogue]
    private let user: UserStore
    private let copy: Copy
    private var index = 0
    /// Répliques montrées, de 1 à `lines.count` ; un de plus : les tournures.
    private var step = 1
    /// Où l'on en était dans les histoires quittées depuis le lancement.
    private var left: [String: Int] = [:]
    /// Les histoires quittées, la dernière au bout : on y revient dans l'ordre.
    private var trail: [Int] = []

    init(stories: [Dialogue] = Dialogue.all, user: UserStore, copy: Copy) {
        self.stories = stories
        self.user = user
        self.copy = copy
        state.title = copy.tabDialogue
        state.storiesLabel = copy.dialogueStories
        state.listenLabel = copy.listen
        state.closeLabel = copy.close
        state.recapTitle = copy.dialogueRecap
        state.listLabel = copy.dialogueList
        state.exampleTitle = copy.dialogueExample
        state.showsGloss = (try? user.setting(Self.glossSetting)) != "off"
        if let saved = try? user.setting(Self.storySetting),
           let found = stories.firstIndex(where: { $0.id == saved }) { index = found }
        refresh()
    }

    public func send(_ action: Action) {
        guard !stories.isEmpty else { return }
        switch action {
        case .appear:
            // Rien n'a pu changer pendant l'absence : ni l'histoire ni la
            // tournure ouverte ne bougent.
            return
        case .advance:
            guard step <= stories[index].lines.count else { return }
            step += 1
        case .rewind:
            guard step > 1 else { return }
            step -= 1
        case .skip:
            // Après la dernière, la première : on ne tombe jamais sur un mur.
            visit((index + 1) % stories.count)
        case .previous:
            // Rien quitté depuis le lancement : celle d'avant dans l'ordre.
            guard let target = trail.popLast() ?? (index > 0 ? index - 1 : nil) else { return }
            go(to: target)
            step = left[stories[index].id] ?? 1
        case .openStories:
            state.isStoryListOpen = true
            return
        case .closeStories:
            state.isStoryListOpen = false
            return
        case .openStory(let target):
            guard stories.indices.contains(target) else { return }
            state.isStoryListOpen = false
            guard target != index else { return }
            visit(target)
        case .openList:
            state.isListOpen = true
            return
        case .closeList:
            state.isListOpen = false
            state.phrase = nil
            return
        case .openPhrase(let id):
            guard stories[index].phrases.indices.contains(id) else { return }
            state.phrase = phrase(id)
            return
        case .closePhrase:
            state.phrase = nil
            return
        case .toggleGloss:
            state.showsGloss.toggle()
            try? user.setSetting(Self.glossSetting, state.showsGloss ? "on" : "off")
        }
        refresh()
    }

    /// Une histoire commencée reprend ; une histoire finie se relit du début.
    private func visit(_ target: Int) {
        trail.append(index)
        go(to: target)
        step = left[stories[index].id].flatMap { $0 <= stories[index].lines.count ? $0 : nil } ?? 1
    }

    private func go(to target: Int) {
        left[stories[index].id] = step
        index = target
        try? user.setSetting(Self.storySetting, stories[index].id)
    }

    private func refresh() {
        guard stories.indices.contains(index) else { return }
        let story = stories[index]
        let isRecap = step > story.lines.count
        state.phrase = nil
        state.isListOpen = false
        state.stories = stories.enumerated().map { number, story in
            StoryRow(id: number, title: story.title, gloss: gloss(story.vi, story.en), isCurrent: number == index)
        }
        state.phrases = story.phrases.indices.map(phrase)
        state.id = story.id
        state.storyTitle = story.title
        state.storyGloss = gloss(story.vi, story.en)
        state.motif = story.motif
        state.lineCount = story.lines.count
        state.bubbles = story.lines.prefix(step).enumerated().map { number, line in
            Bubble(
                id: "\(story.id).\(number)", species: story.cast[line.who], isLeading: line.who == 0,
                text: line.fr, gloss: gloss(line.vi, line.en), segments: Self.segments(of: line, in: story)
            )
        }
        state.recap = isRecap ? state.phrases : nil
        state.glossLabel = state.showsGloss ? copy.dialogueHideGloss : copy.dialogueShowGloss
        state.hint = isRecap ? copy.dialogueNextStory : step == 1 ? copy.dialogueHint : ""
    }

    /// Qui lit l'app en anglais lit l'anglais ; les autres, le vietnamien.
    private func gloss(_ vietnamese: String, _ english: String) -> String {
        copy.ui == .english ? english : vietnamese
    }

    private func phrase(_ id: Int) -> PhraseState {
        let phrase = stories[index].phrases[id]
        return PhraseState(
            id: id, text: phrase.fr, vietnamese: phrase.vi.joined(separator: ", "), english: phrase.en.joined(separator: ", "),
            register: phrase.register?.isEmpty == false ? phrase.register : nil,
            note: phrase.note?.isEmpty == false ? phrase.note : nil,
            example: phrase.example.fr, exampleGloss: phrase.example.vi
        )
    }

    /// La réplique, coupée autour de ses tournures.
    static func segments(of line: Dialogue.Line, in story: Dialogue) -> [Segment] {
        var out: [Segment] = []
        var rest = line.fr[...]
        let marks = (line.marks ?? []).compactMap { mark in line.fr.range(of: mark.text).map { (mark, $0.lowerBound) } }
        for (mark, _) in marks.sorted(by: { $0.1 < $1.1 }) {
            guard let range = rest.range(of: mark.text) else { continue }
            if range.lowerBound > rest.startIndex { out.append(Segment(text: String(rest[..<range.lowerBound]))) }
            out.append(Segment(text: mark.text, phrase: story.phrases.firstIndex { $0.fr == mark.phrase }))
            rest = rest[range.upperBound...]
        }
        if !rest.isEmpty { out.append(Segment(text: String(rest))) }
        return out
    }

    // MARK: Introspection

    public var nodeName: String { "dialogue" }
    public func nodeState() throws -> Data { try Input.encode(state) }
    public var childNode: (any Introspectable)? { nil }
    public var nodeActions: [(name: String, input: String)] {
        [("appear", ""), ("advance", ""), ("rewind", ""), ("skip", ""), ("previous", ""), ("openStories", ""), ("closeStories", ""), ("openStory", "{id}"), ("openList", ""), ("closeList", ""), ("openPhrase", "{id}"), ("closePhrase", ""), ("toggleGloss", "")]
    }

    public func perform(_ action: String, input: Data?) throws -> Bool {
        switch action {
        case "appear": send(.appear)
        case "advance": send(.advance)
        case "rewind": send(.rewind)
        case "skip": send(.skip)
        case "previous": send(.previous)
        case "openStories": send(.openStories)
        case "closeStories": send(.closeStories)
        case "openStory": send(.openStory(try Input.decode(Input.Number.self, input, action: action, expected: "{id}").id))
        case "openList": send(.openList)
        case "closeList": send(.closeList)
        case "openPhrase": send(.openPhrase(try Input.decode(Input.Number.self, input, action: action, expected: "{id}").id))
        case "closePhrase": send(.closePhrase)
        case "toggleGloss": send(.toggleGloss)
        default: return false
        }
        return true
    }
}
