import sqlite3

conn = sqlite3.connect('local_db.sqlite')
cur = conn.cursor()

print("--- CATEGORIES COUNT ---")
cur.execute("SELECT COUNT(*) FROM tracker_categories")
print(cur.fetchone())
cur.execute("SELECT sync_status, COUNT(*) FROM tracker_categories GROUP BY sync_status")
for r in cur.fetchall(): print(r)
