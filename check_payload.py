import sqlite3

conn = sqlite3.connect('local_db.sqlite')
cur = conn.cursor()

print("--- PAYLOAD ---")
cur.execute("SELECT payload_json FROM sync_outbox WHERE table_name = 'tracker_items' LIMIT 2")
for r in cur.fetchall(): print(r)
