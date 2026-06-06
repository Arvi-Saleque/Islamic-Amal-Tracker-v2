import sqlite3

conn = sqlite3.connect('local_db.sqlite')
cur = conn.cursor()

print("--- ALL Miswak CATEGORIES ---")
cur.execute("SELECT id, remote_id, sync_status, name FROM tracker_categories WHERE name = 'Miswak'")
for r in cur.fetchall(): print(r)
