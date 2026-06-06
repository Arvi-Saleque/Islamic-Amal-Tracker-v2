import sqlite3

conn = sqlite3.connect('local_db.sqlite')
cur = conn.cursor()

print("--- PAYLOAD OF Dhikr Items ---")
cur.execute("SELECT id, title, category_id, remote_id FROM tracker_items WHERE title = 'Alhamdulillah'")
for r in cur.fetchall(): print(r)
