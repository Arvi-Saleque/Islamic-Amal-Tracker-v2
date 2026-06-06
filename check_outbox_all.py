import sqlite3

conn = sqlite3.connect('local_db.sqlite')
cur = conn.cursor()

print("--- OUTBOX (tracker_items, ALL) ---")
cur.execute("SELECT table_name, operation_type, attempt_count, status, created_at FROM sync_outbox WHERE table_name = 'tracker_items' ORDER BY created_at DESC LIMIT 5")
for r in cur.fetchall(): print(r)
