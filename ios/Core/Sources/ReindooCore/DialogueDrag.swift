import Foundation

/// Un geste du doigt sur une conversation, et ce qu'il demande. Les répliques
/// déjà dites défilent comme une messagerie ; le geste n'agit qu'au bout :
/// en bas, il fait venir la suivante ; en haut, il remplit l'anneau.
public struct DialogueDrag: Equatable, Sendable {
    public enum Outcome: Equatable, Sendable { case advance, skip, previous }

    /// Un coup de doigt dure moins que cela : il ne remplit pas l'anneau.
    static let flick = 0.25
    /// Ce que le doigt parcourt pour faire le tour de l'anneau.
    static let fullPull = 150.0

    private let canPull: Bool
    private let canAdvance: Bool
    /// Décidé aux premiers points, puis gardé : on ne tourne pas l'histoire en lisant.
    public private(set) var isSideways: Bool?
    /// Où était le doigt quand l'anneau a commencé.
    private var origin: Double?
    /// Un seul tour, de 0 à 1. Plein, il le reste : la liste s'ouvre aussitôt,
    /// sans attendre que le doigt se lève.
    public private(set) var ring = 0.0
    public var isFull: Bool { ring >= 1 }

    /// `atTop`, `atBottom` : où en était la discussion quand le doigt s'est
    /// posé. Arriver au bout en défilant ne déclenche donc rien.
    /// `onHeader` : parti du titre, le geste ouvre la liste de n'importe où.
    public init(atTop: Bool, atBottom: Bool, onHeader: Bool = false) {
        canPull = atTop || onHeader
        canAdvance = atBottom
    }

    public mutating func move(x: Double, y: Double, after seconds: Double) {
        if isSideways == nil, max(abs(x), abs(y)) >= 8 { isSideways = abs(x) > abs(y) }
        guard isSideways == false, canPull, !isFull else { return }
        if origin == nil, y > 0, seconds > Self.flick { origin = min(max(y, 50), 160) }
        if let origin { ring = min(1, max(0, (y - origin) / Self.fullPull)) }
    }

    /// Le doigt se lève. `speed` en points par seconde : un coup bref compte
    /// pour le chemin qu'il aurait fait.
    public func end(x: Double, y: Double, speedX: Double, speedY: Double) -> Outcome? {
        guard let isSideways else { return nil }
        if isSideways {
            let reach = x + speedX * 0.2
            return reach < -120 ? .skip : reach > 120 ? .previous : nil
        }
        return !isFull && canAdvance && y < 0 && y + speedY * 0.2 < -80 ? .advance : nil
    }
}
