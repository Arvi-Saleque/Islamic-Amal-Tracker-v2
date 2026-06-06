import sqlite3

conn = sqlite3.connect('local_db.sqlite')
cur = conn.cursor()

print("--- OUTBOX FOR NEW AMAL ---")
cur.execute("SELECT * FROM sync_outbox WHERE record_remote_id = '0c619b02-c9ea-4705-ba0c-1e646270b22a'")
for r in cur.fetchall(): print(r)

print("--- APP SETTINGS PENDING ---")
cur.execute("SELECT COUNT(*) FROM tracker_items WHERE sync_status = 'pending'")
print("Total pending tracker_items:", cur.fetchone()[0])
