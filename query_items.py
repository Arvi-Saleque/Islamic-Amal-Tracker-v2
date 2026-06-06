import sqlite3

conn = sqlite3.connect('local_db.sqlite')
cur = conn.cursor()

print("--- TRACKER ITEMS (localOnly) ---")
cur.execute("SELECT id, title, category_id, sync_status FROM tracker_items WHERE sync_status = 'local_only'")
for r in cur.fetchall(): print(r)
