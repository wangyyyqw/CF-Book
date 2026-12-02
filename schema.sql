-- CF-Book 原型数据库结构（Cloudflare D1 / SQLite）
CREATE TABLE IF NOT EXISTS uploads (
  upload_id    TEXT PRIMARY KEY,
  filename     TEXT NOT NULL,
  mime         TEXT NOT NULL DEFAULT 'application/octet-stream',
  total_size   INTEGER NOT NULL,
  chunk_size   INTEGER NOT NULL DEFAULT 8388608,
  total_chunks INTEGER NOT NULL,
  sha256       TEXT NOT NULL DEFAULT '',
  status       TEXT NOT NULL DEFAULT 'active',
  owner        TEXT NOT NULL DEFAULT '',
  verified_at  INTEGER NOT NULL DEFAULT 0,
  verify_result TEXT NOT NULL DEFAULT '',
  created_at   INTEGER NOT NULL,
  updated_at   INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS chunks (
  upload_id     TEXT NOT NULL,
  idx           INTEGER NOT NULL,
  size          INTEGER NOT NULL DEFAULT 0,
  sha256        TEXT NOT NULL DEFAULT '',
  status        TEXT NOT NULL DEFAULT 'pending',
  tg_chat_id    TEXT NOT NULL DEFAULT '',
  tg_message_id INTEGER,
  tg_file_id    TEXT NOT NULL DEFAULT '',
  error         TEXT NOT NULL DEFAULT '',
  retries       INTEGER NOT NULL DEFAULT 0,
  updated_at    INTEGER NOT NULL,
  PRIMARY KEY (upload_id, idx)
);

CREATE INDEX IF NOT EXISTS idx_chunks_upload ON chunks(upload_id);
CREATE INDEX IF NOT EXISTS idx_uploads_status ON uploads(status);

-- 书籍元数据
CREATE TABLE IF NOT EXISTS books (
  id          TEXT PRIMARY KEY,
  upload_id   TEXT UNIQUE,
  title       TEXT NOT NULL DEFAULT '',
  author      TEXT NOT NULL DEFAULT '',
  description TEXT NOT NULL DEFAULT '',
  cover       TEXT NOT NULL DEFAULT '',
  format      TEXT NOT NULL DEFAULT '',
  isbn        TEXT NOT NULL DEFAULT '',
  publisher   TEXT NOT NULL DEFAULT '',
  language    TEXT NOT NULL DEFAULT '',
  file_name   TEXT NOT NULL DEFAULT '',
  file_size   INTEGER NOT NULL DEFAULT 0,
  sha256      TEXT NOT NULL DEFAULT '',
  created_by  TEXT NOT NULL DEFAULT '',
  created_at  INTEGER NOT NULL,
  updated_at  INTEGER NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_books_title ON books(title);
CREATE INDEX IF NOT EXISTS idx_books_author ON books(author);
CREATE INDEX IF NOT EXISTS idx_books_created ON books(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_books_sha256 ON books(sha256);

-- 每个账号各自的评分与阅读状态
CREATE TABLE IF NOT EXISTS book_user_state (
  book_id      TEXT NOT NULL,
  user_id      TEXT NOT NULL,
  rating       REAL NOT NULL DEFAULT 0,
  status       TEXT NOT NULL DEFAULT 'unread',
  is_favorite  INTEGER NOT NULL DEFAULT 0,
  comment      TEXT NOT NULL DEFAULT '',
  updated_at   INTEGER NOT NULL,
  PRIMARY KEY (book_id, user_id)
);

CREATE INDEX IF NOT EXISTS idx_bus_book ON book_user_state(book_id);
CREATE INDEX IF NOT EXISTS idx_bus_user ON book_user_state(user_id);

CREATE TABLE IF NOT EXISTS tags (
  id   INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL UNIQUE,
  category TEXT NOT NULL DEFAULT 'other'
);

CREATE TABLE IF NOT EXISTS book_tags (
  book_id TEXT NOT NULL,
  tag_id  INTEGER NOT NULL,
  PRIMARY KEY (book_id, tag_id)
);

CREATE INDEX IF NOT EXISTS idx_book_tags_book ON book_tags(book_id);
CREATE INDEX IF NOT EXISTS idx_book_tags_tag ON book_tags(tag_id);

-- 自定义书架：个人或共享的整理方式
CREATE TABLE IF NOT EXISTS shelves (
  id          TEXT PRIMARY KEY,
  name        TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  scope       TEXT NOT NULL DEFAULT 'shared',
  owner       TEXT NOT NULL DEFAULT '',
  created_by  TEXT NOT NULL DEFAULT '',
  sort_order  INTEGER NOT NULL DEFAULT 0,
  created_at  INTEGER NOT NULL,
  updated_at  INTEGER NOT NULL
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_shelves_scope_owner_name ON shelves(scope, owner, name);

CREATE TABLE IF NOT EXISTS shelf_books (
  shelf_id TEXT NOT NULL,
  book_id  TEXT NOT NULL,
  added_by TEXT NOT NULL DEFAULT '',
  added_at INTEGER NOT NULL,
  PRIMARY KEY (shelf_id, book_id)
);

CREATE INDEX IF NOT EXISTS idx_shelf_books_book ON shelf_books(book_id);

-- 账号
CREATE TABLE IF NOT EXISTS users (
  id            TEXT PRIMARY KEY,
  username      TEXT NOT NULL UNIQUE,
  display_name  TEXT NOT NULL DEFAULT '',
  password_hash TEXT NOT NULL,
  role          TEXT NOT NULL DEFAULT 'member',
  disabled      INTEGER NOT NULL DEFAULT 0,
  created_at    INTEGER NOT NULL,
  updated_at    INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS sessions (
  token_hash TEXT PRIMARY KEY,
  user_id    TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  expires_at INTEGER NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_sessions_user ON sessions(user_id);
CREATE INDEX IF NOT EXISTS idx_sessions_expires ON sessions(expires_at);

-- 登录失败限流：按 IP 与用户名维度记录失败次数与锁定截止时间。瞬态安全数据，不纳入备份。
CREATE TABLE IF NOT EXISTS login_attempts (
  key          TEXT PRIMARY KEY,
  attempts     INTEGER NOT NULL DEFAULT 0,
  first_at     INTEGER NOT NULL DEFAULT 0,
  locked_until INTEGER NOT NULL DEFAULT 0,
  updated_at   INTEGER NOT NULL DEFAULT 0
);

CREATE INDEX IF NOT EXISTS idx_login_attempts_locked ON login_attempts(locked_until);
