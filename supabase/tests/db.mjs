/** Base Postgres en mémoire : tables du projet, puis toutes les migrations du dépôt. */
import { PGlite } from '@electric-sql/pglite';
import { readFileSync, readdirSync } from 'node:fs';

const at = (path) => new URL(path, import.meta.url);

export async function makeDb({ upTo = Infinity } = {}) {
  const db = new PGlite();
  await db.exec(readFileSync(at('./base-schema.sql'), 'utf8'));
  for (const file of readdirSync(at('../migrations/')).filter((f) => f.endsWith('.sql')).sort()) {
    if (Number(file.slice(0, 3)) > upTo) continue;
    try {
      await db.exec(readFileSync(at(`../migrations/${file}`), 'utf8'));
    } catch (e) {
      throw new Error(`${file} : ${e.message}`);
    }
  }
  return db;
}

/** Joue une requête avec les droits d'un visiteur (`null`) ou d'un élève connecté. */
export async function as(db, userId, sql, params = []) {
  await db.query(`select set_config('test.uid', $1, false)`, [userId ?? '']);
  await db.exec(`set role ${userId ? 'authenticated' : 'anon'}`);
  try {
    return (await db.query(sql, params)).rows;
  } finally {
    await db.exec('reset role');
  }
}

export async function rpc(db, userId, fn, args = {}) {
  const keys = Object.keys(args);
  const rows = await as(
    db,
    userId,
    `select public.${fn}(${keys.map((k, i) => `${k} => $${i + 1}`).join(', ')}) as r`,
    Object.values(args)
  );
  return rows[0].r;
}
