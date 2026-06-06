import sqlite3

conn = sqlite3.connect('local_db.sqlite')
cur = conn.cursor()

print("--- TRACKER ITEMS STATUSES ---")
cur.execute("SELECT sync_status, COUNT(*) FROM tracker_items GROUP BY sync_status")
for r in cur.fetchall(): print(r)
