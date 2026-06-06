import sqlite3

conn = sqlite3.connect('local_db.sqlite')
cur = conn.cursor()

print("--- PENDING TRACKER ITEMS IN SQLITE ---")
cur.execute("SELECT id, title, remote_id FROM tracker_items WHERE sync_status = 'pending'")
for r in cur.fetchall(): print(r)

print("--- TRACKER ITEMS IN OUTBOX ---")
cur.execute("SELECT record_remote_id, status, error_message FROM sync_outbox WHERE table_name = 'tracker_items'")
for r in cur.fetchall(): print(r)
