import sqlite3

conn = sqlite3.connect('local_db.sqlite')
cur = conn.cursor()

cur.execute("SELECT id, name, remote_id FROM tracker_categories WHERE name LIKE '%Masnun%'")
for r in cur.fetchall(): print(r)
