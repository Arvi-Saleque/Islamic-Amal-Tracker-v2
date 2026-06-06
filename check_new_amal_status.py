import sqlite3

conn = sqlite3.connect('local_db.sqlite')
cur = conn.cursor()

print("--- NEW AMAL IN SQLITE ---")
cur.execute("SELECT id, title, remote_id, sync_status FROM tracker_items WHERE title = 'new amal'")
for r in cur.fetchall(): print(r)
