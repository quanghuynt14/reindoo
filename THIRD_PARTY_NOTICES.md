# Third-party notices

The MIT License in this repository covers Reindoo's own code. It does not cover the material below.

## Dictionary data

The data is compiled by [dictionnaire](https://github.com/quanghuynt14/dictionnaire). This repository stores none of it beyond a few sample entries used by tests, some of them from earlier versions built on Wiktionary. The iOS build downloads the compiled data and bundles it in the app.

### French–Vietnamese and Vietnamese–French

The app and the site bundle or serve only entries written for Reindoo: 9,733 French–Vietnamese and, in the app, 9,364 Vietnamese–French. Claude wrote them, and every example sentence. Their meanings and examples take nothing from Wiktionary. The English equivalents of the most common words, and the ninety-nine short conversations of the app, were also written by Claude: one agent drafts, another reviews. Aligned subtitles and sentence pairs from [OPUS](https://opus.nlpl.eu) ([OpenSubtitles](https://www.opensubtitles.org) and [Tatoeba](https://tatoeba.org)) served as evidence of usage; none of their text is published.

- The French pronunciations, word frequencies and part of the inflected forms are derived from [Lexique 3.83](http://www.lexique.org) by Boris New and Christophe Pallier, under the [Creative Commons Attribution-ShareAlike 4.0 License](https://creativecommons.org/licenses/by-sa/4.0/). Changes: its phonetic codes are converted to the International Phonetic Alphabet, and some pronunciations are corrected.
- The conjugated forms that lead to a French verb come from [Verbiste](https://github.com/bretttolbert/verbecc) by Pierre Sarrazin, under the [GNU General Public License](https://www.gnu.org/licenses/gpl-2.0.html).
- In the app, 1,096 French entries carry a memory note. Claude wrote it from the etymology sections of the [French](https://fr.wiktionary.org) and [English](https://en.wiktionary.org) Wiktionaries, under the [Creative Commons Attribution-ShareAlike 4.0 License](https://creativecommons.org/licenses/by-sa/4.0/). [`data/memo-fr.jsonl`](https://github.com/quanghuynt14/dictionnaire/blob/main/data/memo-fr.jsonl) names the exact revisions each note was written from. English entries have the same kind of notes, in `data/memo-en.jsonl`.
- The Vietnamese words are ranked by their frequency in the OpenSubtitles corpus of OPUS: P. Lison and J. Tiedemann, *OpenSubtitles2016: Extracting Large Parallel Corpora from Movie and TV Subtitles*, LREC 2016.

### English–Vietnamese

The entries come from the [Vietnamese Wiktionary](https://vi.wiktionary.org), with French meanings from the [French Wiktionary](https://fr.wiktionary.org), both extracted by [kaikki.org](https://kaikki.org). Wiktionary text is available under the [Creative Commons Attribution-ShareAlike 4.0 License](https://creativecommons.org/licenses/by-sa/4.0/). Claude corrected 1,471 of the 3,000 most common words for Reindoo: senses reordered or removed, typing errors fixed, missing meanings and examples added. It also rewrote 37 slurs and offensive words, which now carry a warning. A few more entries are added by Reindoo. [`data/edits-en.jsonl`](https://github.com/quanghuynt14/dictionnaire/blob/main/data/edits-en.jsonl) lists every change. The app links each Wiktionary entry back to its page.

Words are ranked by the English list of [FrequencyWords](https://github.com/hermitdave/FrequencyWords), under the [Creative Commons Attribution-ShareAlike 4.0 License](https://creativecommons.org/licenses/by-sa/4.0/). The American pronunciations come from the [CMU Pronouncing Dictionary](https://github.com/cmusphinx/cmudict), Copyright (C) 1993-2015 Carnegie Mellon University, under its [BSD-style license](https://github.com/cmusphinx/cmudict/blob/master/LICENSE), converted to the International Phonetic Alphabet. Irregular forms come from [WordNet](https://wordnet.princeton.edu), under the [WordNet License](https://wordnet.princeton.edu/license-and-commercial-use).

### French conjugation

The conjugation tables and the reverse lookup (from a conjugated form to its verb and tense) come from `data/verbs.json` in [conjugaison](https://github.com/quanghuynt14/conjugaison). It derives from [Verbiste](https://github.com/bretttolbert/verbecc) by Pierre Sarrazin, under the [GNU General Public License](https://www.gnu.org/licenses/gpl-2.0.html), for the forms, and from [Lexique 3.83](http://www.lexique.org) by Boris New and Christophe Pallier, under the [Creative Commons Attribution-ShareAlike 4.0 License](https://creativecommons.org/licenses/by-sa/4.0/), for the choice of the 2,004 most frequent verbs. The iOS build downloads the file and bundles it in the app; this repository keeps nine of its verbs as test samples.

### Reindoo Hán Việt

Since version 1.1, Reindoo Hán Việt, the Chinese–Vietnamese edition, bundles only entries written for it: 5,505 Chinese–Vietnamese and 4,999 Vietnamese–Chinese, the most frequent words of each direction. Nothing in it is taken from Wiktionary. Claude Opus drafted each entry from evidence, then a second Claude pass checked it. The evidence included the Vietnamese and English Wiktionaries and Chinese–Vietnamese sentence pairs from TED Talks; none of their text is published. A mark next to an equivalent says whether Wiktionary or the sentence pairs confirm it.

- The pinyin and traditional spelling of each Chinese headword come from [CC-CEDICT](https://cc-cedict.org), under the [Creative Commons Attribution-ShareAlike 4.0 License](https://creativecommons.org/licenses/by-sa/4.0/).
- The Hán Việt readings were written by Claude and compared with the kVietnamese field of the [Unicode Han Database (Unihan)](https://www.unicode.org/charts/unihan.html), under the [Unicode License](https://www.unicode.org/license.txt). Unihan's readings are not published.
- Simplified and traditional spellings are matched with the character tables of [OpenCC](https://github.com/BYVoid/OpenCC), under the [Apache License 2.0](https://www.apache.org/licenses/LICENSE-2.0).
- Words are ranked by the Chinese and Vietnamese lists of [FrequencyWords](https://github.com/hermitdave/FrequencyWords), under the [Creative Commons Attribution-ShareAlike 4.0 License](https://creativecommons.org/licenses/by-sa/4.0/).

The examples:

- Chinese–Vietnamese: 696 Chinese sentences from [Tatoeba](https://tatoeba.org), under the [Creative Commons Attribution 2.0 France License](https://creativecommons.org/licenses/by/2.0/fr/), each with a Vietnamese translation written for Reindoo.
- Vietnamese–Chinese: 508 sentences from Tatoeba, and 11,056 short sentences written with Claude.

The data lives in [dictionnaire](https://github.com/quanghuynt14/dictionnaire) (`data/han-zh.jsonl`, `data/han-vz.jsonl`, `data/han-hanviet.jsonl`), built by `scripts/emit_han.py`.

Its app icon is derived from Reindoo's by `ios/scripts/han-icon.py`; the 漢 seal is drawn stroke by stroke, without a font.

## SQLite

`ios/Core/Sources/CSQLite` contains the [SQLite](https://sqlite.org) amalgamation, which its authors have placed in the public domain.

## Reel scenes

The animated scenes behind the iOS reel (`ios/Core/Sources/ReindooCore/Scenery`) are ported from the `theme-examples` plugin for Claude Code, version 0.4.3, by Anthropic, under the [Apache License 2.0](ios/Core/Licenses/theme-examples-Apache-2.0.txt).

Changes: the TypeScript scene generators were rewritten in Swift and emit a typed scene model instead of SVG text. Each scene keeps its original layout and gains a portrait layout for a phone. Aurora Snow combines two of them.

## Other dependencies

The web app and the API use the npm packages listed in `pnpm-lock.yaml`, each under its own license.
