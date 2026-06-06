import sqlite3

conn = sqlite3.connect('local_db.sqlite')
cur = conn.cursor()

cur.execute("SELECT id, title, remote_id, sync_status FROM tracker_items")
for r in cur.fetchall(): print(r)
