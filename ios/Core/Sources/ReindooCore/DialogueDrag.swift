import Foundation

/// Un geste du doigt sur une conversation, et ce qu'il demande. Les répliques
/// déjà dites défilent comme une messagerie ; le geste n'agit qu'au bout :
/// en bas, il fait venir la suivante ; en haut, il remplit l'anneau.
public struct DialogueDrag: Equatable, Sendable {
    public enum Outcome: Equatable, Sendable { case advance, skip, previous }

    /// Un coup de doigt dure moins que cela : l'anneau le suit, sans se fermer.
    static let flick = 0.25
    static let almost = 0.95
    /// Ce que le doigt parcourt pour faire le tour de l'anneau.
    static let fullPull = 170.0

    /// D'où l'anneau se compte : le point et l'instant où le doigt a tenu le
    /// haut de la discussion. Rien tant qu'il n'y est pas arrivé.
    private var origin: Origin?
    private struct Origin: Equatable { var y = 0.0, seconds = 0.0 }
    private let canAdvance: Bool
    /// Décidé aux premiers points, puis gardé : on ne tourne pas l'histoire en lisant.
    public private(set) var isSideways: Bool?
    /// Un seul tour, de 0 à 1. Plein, il le reste : la liste s'ouvre aussitôt,
    /// sans attendre que le doigt se lève.
    public private(set) var ring = 0.0
    public var isFull: Bool { ring >= 1 }

    /// `atTop`, `atBottom` : où en était la discussion quand le doigt s'est
    /// posé. Arriver en bas en défilant ne déclenche donc rien.
    /// `onHeader` : parti du titre, le geste ouvre la liste de n'importe où.
    public init(atTop: Bool, atBottom: Bool, onHeader: Bool = false) {
        origin = atTop || onHeader ? Origin() : nil
        canAdvance = atBottom
    }

    /// `atTop` : où en est la discussion maintenant. Le doigt qui la ramène en
    /// haut continue sur l'anneau, sans se relever.
    public mutating func move(x: Double, y: Double, after seconds: Double, atTop: Bool = false) {
        if isSideways == nil, max(abs(x), abs(y)) >= 8 { isSideways = abs(x) > abs(y) }
        guard isSideways == false, !isFull else { return }
        if origin == nil, atTop { origin = Origin(y: y, seconds: seconds) }
        guard let origin else { return }
        ring = min(seconds - origin.seconds > Self.flick ? 1 : Self.almost, max(0, (y - origin.y) / Self.fullPull))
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
