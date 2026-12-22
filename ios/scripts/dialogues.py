#!/usr/bin/env python3
"""Pose les histoires de `dictionnaire` (data/histoires.jsonl) dans Core.

    python3 ios/scripts/dialogues.py ../dictionnaire/data/histoires.jsonl

Trois histoires, à l'essai : elles tiennent dans un fichier Swift. Quand il y en
aura trente, elles iront dans le lexique, avec le reste du contenu.
"""

import json
import pathlib
import sys

OUT = pathlib.Path(__file__).resolve().parent.parent / "Core/Sources/ReindooCore/Dialogue/DialogueData.swift"

rows = [json.loads(l) for l in open(sys.argv[1], encoding="utf-8") if l.strip()]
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
