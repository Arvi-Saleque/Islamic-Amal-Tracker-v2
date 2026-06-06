import sqlite3

conn = sqlite3.connect('local_db.sqlite')
cur = conn.cursor()

print("--- OUTBOX ---")
cur.execute("SELECT table_name, operation_type, attempt_count, status, error_message FROM sync_outbox WHERE status != 'synced'")
for r in cur.fetchall(): print(r)

print("\n--- TRACKER CATEGORIES (localOnly) ---")
cur.execute("SELECT id, name, user_id, sync_status FROM tracker_categories WHERE sync_status = 'localOnly'")
for r in cur.fetchall(): print(r)

print("\n--- TRACKER CATEGORIES (ALL) ---")
cur.execute("SELECT id, name, user_id, sync_status FROM tracker_categories LIMIT 5")
for r in cur.fetchall(): print(r)
