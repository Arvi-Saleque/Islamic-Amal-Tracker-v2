import sqlite3

conn = sqlite3.connect('local_db.sqlite')
cur = conn.cursor()

print("--- CATEGORIES ---")
cur.execute("SELECT id, remote_id, name FROM tracker_categories WHERE id = 'category_daily_amal_miswak'")
for r in cur.fetchall(): print(r)
