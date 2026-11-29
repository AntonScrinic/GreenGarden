# SQLite setup. The database file is created automatically on first start.
#
# To add your own entity: add a CREATE TABLE below, then copy the pattern
# of app/notes.py for its routes.

import os
import sqlite3
from datetime import datetime, timezone
from pathlib import Path

# The project folder (the one holding requirements.txt), regardless of the
# current working directory — so app.db always lands in the same place.
BASE_DIR = Path(os.environ.get("DATA_DIR", Path(__file__).resolve().parent.parent))
BASE_DIR.mkdir(parents=True, exist_ok=True)

_SCHEMA = """
CREATE TABLE IF NOT EXISTS users (
  id            INTEGER PRIMARY KEY AUTOINCREMENT,
  email         TEXT    NOT NULL UNIQUE,
  password_hash TEXT    NOT NULL,
  name          TEXT    NOT NULL,
  created_at    TEXT    NOT NULL
);

CREATE TABLE IF NOT EXISTS refresh_tokens (
  token_hash TEXT PRIMARY KEY,
  user_id INTEGER NOT NULL REFERENCES users(id),
  expires_at INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS plants (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER NOT NULL REFERENCES users(id),
  name TEXT NOT NULL,
  species TEXT NOT NULL DEFAULT '',
  photo_url TEXT,
  watering_interval_days INTEGER NOT NULL CHECK(watering_interval_days >= 1)
);
CREATE TABLE IF NOT EXISTS watering_logs (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  plant_id INTEGER NOT NULL REFERENCES plants(id) ON DELETE CASCADE,
  date TEXT NOT NULL,
  note TEXT
);
CREATE TABLE IF NOT EXISTS reminders (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  plant_id INTEGER NOT NULL REFERENCES plants(id) ON DELETE CASCADE,
  type TEXT NOT NULL,
  due_date TEXT NOT NULL,
  is_done INTEGER NOT NULL DEFAULT 0
);
CREATE TABLE IF NOT EXISTS notes (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id    INTEGER NOT NULL REFERENCES users (id),
  title      TEXT    NOT NULL,
  content    TEXT    NOT NULL DEFAULT '',
  created_at TEXT    NOT NULL
);

CREATE TABLE IF NOT EXISTS files (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id    INTEGER NOT NULL REFERENCES users (id),
  name       TEXT    NOT NULL,
  mime_type  TEXT    NOT NULL,
  size       INTEGER NOT NULL,
  path       TEXT    NOT NULL,
  created_at TEXT    NOT NULL
);
"""

# The single database connection, opened (and the schema applied) at import
# time. All route handlers are `async def`, so they all run on the event
# loop's single thread — one shared connection is safe here.
# isolation_level=None = autocommit: every INSERT/UPDATE/DELETE is written
# to disk immediately, which is what gives persistence across restarts.
conn = sqlite3.connect(
    BASE_DIR / "app.db", check_same_thread=False, isolation_level=None
)
conn.row_factory = sqlite3.Row  # rows behave like dicts: row["title"]
conn.execute("PRAGMA foreign_keys = ON")
conn.executescript(_SCHEMA)


def now_iso():
    """Current UTC time in ISO-8601, the format used for all timestamps."""
    return (
        datetime.now(timezone.utc)
        .isoformat(timespec="milliseconds")
        .replace("+00:00", "Z")
    )
