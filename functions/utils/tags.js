import { dbAll, dbGet, dbRun } from './db.js';

const MAX_TAGS_PER_BOOK = 10;
const MAX_TAG_LENGTH = 20;

export function parseTagInput(value) {
  const items = Array.isArray(value) ? value : String(value ?? '').split(/[,，、]/);
  const names = [];
  for (const item of items) {
    const name = String(item).replace(/\s+/g, ' ').trim();
    if (!name) continue;
    if (name.length > MAX_TAG_LENGTH) return { error: `标签“${name.slice(0, MAX_TAG_LENGTH)}…”超过 ${MAX_TAG_LENGTH} 字` };
    if (!names.includes(name)) names.push(name);
  }
  if (names.length > MAX_TAGS_PER_BOOK) return { error: `每本书最多 ${MAX_TAGS_PER_BOOK} 个标签` };
  return { names };
}

export async function replaceBookTags(env, bookId, names) {
  await dbRun(env, 'DELETE FROM book_tags WHERE book_id = ?', bookId);
  for (const name of names) {
    await dbRun(env, 'INSERT OR IGNORE INTO tags (name) VALUES (?)', name);
    const row = await dbGet(env, 'SELECT id FROM tags WHERE name = ?', name);
    if (row) await dbRun(env, 'INSERT OR IGNORE INTO book_tags (book_id, tag_id) VALUES (?, ?)', bookId, row.id);
  }
}

export async function bookTagDetails(env, bookId) {
  return dbAll(
    env,
    `SELECT t.id, t.name FROM book_tags bt JOIN tags t ON t.id = bt.tag_id
      WHERE bt.book_id = ? ORDER BY t.name`,
    bookId
  );
}

export async function bookTagDetailsMany(env, bookIds) {
  if (!bookIds.length) return new Map();
  const marks = bookIds.map(() => '?').join(',');
  const rows = await dbAll(
    env,
    `SELECT bt.book_id, t.id, t.name FROM book_tags bt JOIN tags t ON t.id = bt.tag_id
      WHERE bt.book_id IN (${marks}) ORDER BY bt.book_id, t.name`,
    ...bookIds
  );
  const result = new Map(bookIds.map((id) => [id, []]));
  for (const row of rows) {
    const { book_id: bookId, ...tag } = row;
    result.get(bookId)?.push(tag);
  }
  return result;
}

export async function listTags(env, { includeUnused = true } = {}) {
  const rows = await dbAll(
    env,
    `SELECT t.id, t.name, COUNT(bt.book_id) AS count
       FROM tags t LEFT JOIN book_tags bt ON bt.tag_id = t.id
      GROUP BY t.id, t.name ORDER BY count DESC, t.name`
  );
  const tags = rows
    .map((row) => ({ id: row.id, name: row.name, count: Number(row.count) || 0 }))
    .filter((tag) => includeUnused || tag.count > 0);
  const untagged = await dbGet(
    env,
    'SELECT COUNT(*) AS count FROM books b WHERE NOT EXISTS (SELECT 1 FROM book_tags bt WHERE bt.book_id = b.id)'
  );
  return { tags, untaggedCount: Number(untagged?.count) || 0 };
}
