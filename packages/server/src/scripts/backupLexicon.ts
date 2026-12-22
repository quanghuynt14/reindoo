/**
 * Sauver une langue du lexique avant de la recharger, et la remettre.
 *
 *   node --env-file deploy/.env.production \
 *     packages/server/src/scripts/backupLexicon.ts export french french.ejson.gz
 *   node ... backupLexicon.ts restore french.ejson.gz
 *
 * Un fichier compressé, un document par ligne, en EJSON : les `_id` y sont, et
 * c'est eux que visent l'historique et les favoris. Après un retour en arrière,
 * une ligne d'historique retrouve son mot.
 *
 * Le retour suit l'ordre de `seedLexicon.ts` : on écrit, puis on efface. Et on
 * n'efface qu'après avoir lu le fichier jusqu'au bout.
 */

import type { AnyBulkWriteOperation, Document } from 'mongodb';
import { createReadStream, createWriteStream } from 'node:fs';
import process from 'node:process';
import { createInterface } from 'node:readline';
import { Readable } from 'node:stream';
import { pipeline } from 'node:stream/promises';
import { createGunzip, createGzip } from 'node:zlib';
import { BSON, MongoClient } from 'mongodb';

const { EJSON } = BSON;
const BATCH = 2000;
const COLLECTIONS = ['dictionary', 'dictionary_forms'];

type Database = ReturnType<MongoClient['db']>;

async function exportLanguage(db: Database, language: string, file: string) {
  const counts = new Map<string, number>();
  async function* rows() {
    for (const name of COLLECTIONS) {
      for await (const doc of db.collection(name).find({ sourceLanguage: language })) {
        counts.set(name, (counts.get(name) ?? 0) + 1);
        yield `${EJSON.stringify({ _collection: name, ...doc }, { relaxed: false })}\n`;
      }
    }
  }
  // `wx` : une sauvegarde n'en écrase pas une autre.
  await pipeline(Readable.from(rows()), createGzip(), createWriteStream(file, { flags: 'wx' }));
  for (const name of COLLECTIONS) console.log(`  ${name.padEnd(18)} ${counts.get(name) ?? 0} sauvés`);
}

async function restore(db: Database, file: string) {
  const input = createReadStream(file).pipe(createGunzip());
  const buffers = new Map<string, AnyBulkWriteOperation[]>(COLLECTIONS.map((name) => [name, []]));
  const kept = new Map<string, Set<string>>(COLLECTIONS.map((name) => [name, new Set<string>()]));
  const languages = new Set<string>();

  const flush = async (name: string) => {
    const ops = buffers.get(name)!;
    if (ops.length > 0) await db.collection(name).bulkWrite(ops, { ordered: false });
    buffers.set(name, []);
  };

  for await (const line of createInterface({ input, crlfDelay: Infinity })) {
    if (!line.trim()) continue;
    const { _collection: name, ...doc } = EJSON.parse(line, { relaxed: false }) as Document;
    const ops = buffers.get(name);
    if (!ops) throw new Error(`collection inattendue : ${name}`);
    languages.add(String(doc['sourceLanguage']));
    kept.get(name)!.add(String(doc['_id']));
    ops.push({ replaceOne: { filter: { _id: doc['_id'] }, replacement: doc, upsert: true } });
    if (ops.length >= BATCH) await flush(name);
  }
  for (const name of COLLECTIONS) await flush(name);

  const [language] = languages;
  if (!language || languages.size > 1) throw new Error(`une langue attendue, lu : ${[...languages].join(', ') || 'rien'}`);

  // Ce que la sauvegarde ne contient pas est venu après elle.
  for (const name of COLLECTIONS) {
    const ids = kept.get(name)!;
    if (ids.size === 0) throw new Error(`${name} est vide dans ${file} — rien n'a été effacé`);
    const later = [];
    for await (const { _id } of db.collection(name).find({ sourceLanguage: language }, { projection: { _id: 1 } })) {
      if (!ids.has(String(_id))) later.push(_id);
    }
    for (let i = 0; i < later.length; i += BATCH) {
      await db.collection(name).deleteMany({ _id: { $in: later.slice(i, i + BATCH) } });
    }
    console.log(`  ${name.padEnd(18)} ${ids.size} remis, ${later.length} effacés`);
  }
}

async function main() {
  const [action, ...args] = process.argv.slice(2);
  const wellFormed = (action === 'export' && args.length === 2) || (action === 'restore' && args.length === 1);
  if (!wellFormed) {
    console.error('usage: backupLexicon.ts export <langue> <fichier.ejson.gz> | restore <fichier.ejson.gz>');
    process.exit(1);
  }

  const url = process.env['MONGODB_URL'];
  if (!url) throw new Error('MONGODB_URL manquant');

  const client = new MongoClient(url, { serverSelectionTimeoutMS: 15000 });
  await client.connect();
  try {
    const db = client.db(process.env['MONGODB_DB_NAME'] || 'practice');
    if (action === 'export') await exportLanguage(db, args[0]!, args[1]!);
    else await restore(db, args[0]!);
  } finally {
    await client.close();
  }
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
