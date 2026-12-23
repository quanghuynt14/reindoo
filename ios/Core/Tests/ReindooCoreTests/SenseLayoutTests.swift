import Foundation
import Testing
@testable import ReindooCore

/// Comment les sens se rangent : un sens qui redit la tête s'efface, une
/// carte par catégorie, une longue carte se replie.
@MainActor
@Suite struct SenseLayout {
    private func sense(_ index: Int, _ explain: String, category: String? = nil, heading: String? = nil, language: Language = .vietnamese) -> EntryViewModel.SenseState {
        EntryViewModel.SenseState(
            index: index, number: index + 1, heading: heading, language: language, category: category,
            explain: explain, also: nil, alsoTag: nil, note: nil, examples: [],
            synonymsTitle: "", synonyms: [], antonymsTitle: "", antonyms: []
        )
    }

    @Test func aSenseThatOnlyRepeatsTheTopLineGoes() {
        let senses = [sense(0, "Học sinh.", category: "Danh từ", heading: "Tiếng Việt"), sense(1, "Học trò, môn đệ.")]
        let kept = EntryViewModel.withoutEcho(senses, of: ["học sinh"])
        #expect(kept.map(\.explain) == ["Học trò, môn đệ."])
        // Le titre et la catégorie passent au suivant ; le numéro repart de 1.
        #expect(kept[0].heading == "Tiếng Việt")
        #expect(kept[0].category == "Danh từ")
        #expect(kept[0].number == 1)
        #expect(kept[0].index == 0)
    }

    @Test func aSenseThatSaysMoreStays() {
        var richer = sense(0, "học sinh")
        richer.examples = [Example(sourceSentence: "Un bon élève.", targetTranslation: "Một học sinh giỏi.")]
        #expect(EntryViewModel.withoutEcho([richer], of: ["học sinh"]).count == 1)
        #expect(EntryViewModel.withoutEcho([sense(0, "Học sinh, học trò.")], of: ["học sinh"]).count == 1)
        // Une précision que la tête a perdue, comme la mise en garde d'une insulte.
        #expect(EntryViewModel.withoutEcho([sense(0, "Học sinh (từ miệt thị, không nên dùng).")], of: ["học sinh"]).count == 1)
    }

    @Test func oneCardPerCategoryAndALongOneFolds() {
        let copy = Copy(.vietnamese)
        let senses = [sense(0, "a", category: "Danh từ")] + (1...7).map { sense($0, "v\($0)", category: $0 == 1 ? "Động từ" : nil) }
        let groups = EntryViewModel.groups(of: senses, unfolded: [], copy: copy)
        #expect(groups.map(\.category) == ["Danh từ", "Động từ"])
        #expect(groups[0].shown == [0])
        #expect(groups[0].moreLabel == nil)
        // Sept sens : quatre se lisent, trois attendent.
        #expect(groups[1].shown == [1, 2, 3, 4])
        #expect(groups[1].moreLabel == "Xem thêm 3 nghĩa")
        let open = EntryViewModel.groups(of: senses, unfolded: [1], copy: copy)
        #expect(open[1].shown == Array(1...7))
        #expect(open[1].moreLabel == nil)
    }

    @Test func fiveSensesDoNotFold() {
        let senses = (0..<5).map { sense($0, "s\($0)") }
        let groups = EntryViewModel.groups(of: senses, unfolded: [], copy: Copy(.english))
        #expect(groups.count == 1)
        #expect(groups[0].shown.count == 5)
    }
}
