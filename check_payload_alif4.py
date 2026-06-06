import sqlite3

conn = sqlite3.connect('local_db.sqlite')
cur = conn.cursor()

print("--- PAYLOAD OF alif4 ---")
cur.execute("SELECT payload_json FROM sync_outbox WHERE table_name = 'tracker_items' ORDER BY created_at DESC LIMIT 1")
for r in cur.fetchall(): print(r)
