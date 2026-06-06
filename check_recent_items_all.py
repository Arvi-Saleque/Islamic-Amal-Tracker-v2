import sqlite3

conn = sqlite3.connect('local_db.sqlite')
cur = conn.cursor()

print("--- ALL TRACKER ITEMS DESC ---")
cur.execute("SELECT id, title, section, sync_status, created_at FROM tracker_items ORDER BY created_at DESC LIMIT 10")
for r in cur.fetchall(): print(r)
