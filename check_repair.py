import sqlite3

conn = sqlite3.connect('local_db.sqlite')
cur = conn.cursor()

print("--- LOCAL_ONLY CATEGORIES ---")
cur.execute("SELECT id, user_id, sync_status, name FROM tracker_categories WHERE sync_status = 'local_only'")
cats = cur.fetchall()
print(f"Total local_only categories: {len(cats)}")

if len(cats) > 0:
    print("Example:", cats[0])

# Get outbox categories
cur.execute("SELECT operation_id, table_name, status FROM sync_outbox WHERE table_name = 'tracker_categories'")
outbox = cur.fetchall()
print(f"Total outbox tracker_categories: {len(outbox)}")
