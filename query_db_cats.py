import sqlite3

conn = sqlite3.connect('local_db.sqlite')
cur = conn.cursor()

print("--- OUTBOX (ALL tracker_categories) ---")
cur.execute("SELECT table_name, operation_type, attempt_count, status, error_message FROM sync_outbox WHERE table_name = 'tracker_categories'")
for r in cur.fetchall(): print(r)
