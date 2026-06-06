import sqlite3

conn = sqlite3.connect('local_db.sqlite')
cur = conn.cursor()

print("--- RECENT TRACKER ITEMS ---")
cur.execute("SELECT id, title, sync_status, created_at FROM tracker_items ORDER BY created_at DESC LIMIT 5")
for r in cur.fetchall(): print(r)
