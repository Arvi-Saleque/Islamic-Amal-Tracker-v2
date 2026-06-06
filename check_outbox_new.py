import sqlite3

conn = sqlite3.connect('local_db.sqlite')
cur = conn.cursor()

print("--- OUTBOX (tracker_items, not synced) ---")
cur.execute("SELECT operation_id, table_name, operation_type, attempt_count, status, error_message FROM sync_outbox WHERE table_name = 'tracker_items' AND status != 'synced'")
for r in cur.fetchall(): print(r)
