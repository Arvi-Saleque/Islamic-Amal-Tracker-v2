import os
import json
from supabase import create_client

url = os.environ.get("SUPABASE_URL", "https://xwrbmnsswxaytatzvhnh.supabase.co")
key = os.environ.get("SUPABASE_KEY")

if not key:
    print("SUPABASE_KEY not set")
    exit(1)

supabase = create_client(url, key)

res = supabase.table('tracker_items').select('id, title').execute()
print(res.data)

res = supabase.table('daily_amal_logs').select('id, tracker_item_id').execute()
print(res.data)
