import sqlite3

conn = sqlite3.connect('local_db.sqlite')
cur = conn.cursor()

print("--- CATEGORIES LOCAL ONLY USER IDs ---")
cur.execute("SELECT id, user_id, sync_status FROM tracker_categories WHERE sync_status = 'local_only'")
for r in cur.fetchall(): print(r)
