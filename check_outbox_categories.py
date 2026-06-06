import sqlite3

conn = sqlite3.connect('local_db.sqlite')
cur = conn.cursor()

print("--- OUTBOX (tracker_categories) ---")
cur.execute("SELECT status, COUNT(*) FROM sync_outbox WHERE table_name = 'tracker_categories' GROUP BY status")
for r in cur.fetchall(): print(r)
