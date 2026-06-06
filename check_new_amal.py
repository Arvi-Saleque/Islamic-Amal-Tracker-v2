import sqlite3

conn = sqlite3.connect('local_db.sqlite')
cur = conn.cursor()

print("--- NEW AMAL IN SQLITE ---")
cur.execute("SELECT id, remote_id, title, sync_status FROM tracker_items WHERE title = 'new amal'")
for r in cur.fetchall(): print(r)

print("--- OUTBOX ---")
cur.execute("SELECT operation_id, table_name, status, error_message FROM sync_outbox")
for r in cur.fetchall(): print(r)
