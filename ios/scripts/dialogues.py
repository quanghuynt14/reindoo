#!/usr/bin/env python3
"""Pose les histoires de `dictionnaire` (data/histoires.jsonl) dans Core.

    python3 ios/scripts/dialogues.py ../dictionnaire/data/histoires.jsonl

Les trois premières ouvrent toujours l'onglet. Les autres se mélangent, toujours
de la même façon : ni les mêmes animaux ni le même décor deux fois de suite, et
les histoires qui se ressemblent (`TWINS`) loin l'une de l'autre.
"""

import json
import pathlib
import random
import sys

OUT = pathlib.Path(__file__).resolve().parent.parent / "Core/Sources/ReindooCore/Dialogue/DialogueData.swift"

# Même ressort de chute : à ne pas lire à la file.
TWINS = [{"prenom", "rencard", "reveil", "cadeau"}, {"jalousie", "mauvais-message", "confidence"},
         {"croissant", "addition", "cles"}, {"pari", "gps"}]
APART = 6


def shuffled(rows):
    fixed, rest = rows[:3], rows[3:]
    rng = random.Random(99)
    rng.shuffle(rest)
    out = list(fixed)
    while rest:
        def cost(row):
            last = out[-1]
            twins = sum(row["id"] in t and o["id"] in t for t in TWINS for o in out[-APART:])
            return (10 * twins + 4 * len(set(row["cast"]) & set(last["cast"])) + 2 * (row["place"] == last["place"])
                    + len(set(row["cast"]) & set(out[-2]["cast"])))
        best = min(rest, key=cost)
        rest.remove(best)
        out.append(best)
    return out


rows = shuffled([json.loads(l) for l in open(sys.argv[1], encoding="utf-8") if l.strip()])
body = "\n".join(json.dumps(r, ensure_ascii=False) for r in rows)
assert '"""' not in body
OUT.write_text(f'''// Écrit par ios/scripts/dialogues.py : ne pas corriger ici, mais dans
// `dictionnaire`, data/histoires.jsonl.

extension Dialogue {{
    /// Une histoire par ligne, en JSON.
    static let source = #"""
{body}
"""#
}}
''', encoding="utf-8")
print(f"{len(rows)} histoires -> {OUT.name}")
