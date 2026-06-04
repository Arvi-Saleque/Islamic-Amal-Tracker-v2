import os
import re

source_file = r"d:\work\app development\IAM v2\supabase\migrations\0027_phase10_conflict_handling.sql"
dest_file = r"d:\work\app development\IAM v2\supabase\migrations\0028_phase12_rpc_validation.sql"

with open(source_file, 'r', encoding='utf-8') as f:
    sql = f.read()

# Replace the migration header
sql = sql.replace('Migration 0027: Phase 10 Conflict Handling', 'Migration 0028: Phase 12 Security Hardening RPC Validation')

# We need to find every "elsif table_name = 'xyz' then" 
# and then find the corresponding "on conflict (id) do update ... ;"
# and append " where xyz.user_id = excluded.user_id;" before the semicolon.

tables = [
    'app_settings', 'tracker_categories', 'tracker_items',
    'daily_amal_logs', 'dhikr_items', 'dhikr_logs', 'reading_items', 'reading_logs',
    'prayer_logs', 'kaza_trackers', 'kaza_logs', 'dua_user_states',
    'reminder_categories', 'reminder_rules'
]

for table in tables:
    # Match the specific table's DO UPDATE block
    # We look for "version = table_name.version + 1" to know which table is being updated,
    # then we replace the final "metadata_json = excluded.metadata_json;"
    # wait, some tables might not end with metadata_json. 
    # Let's use a regex that finds "on conflict (id) do update set ... ;"
    
    # We can match:
    # version = {table}.version + 1,(.*?;)
    
    pattern = rf"(version = {table}\.version \+ 1.*?)(;)"
    replacement = rf"\1 where {table}.user_id = excluded.user_id;"
    
    sql = re.sub(pattern, replacement, sql, flags=re.DOTALL)

with open(dest_file, 'w', encoding='utf-8') as f:
    f.write(sql)

print("Generated 0028_phase12_rpc_validation.sql successfully.")
