import datetime

timestamps = [1780742114, 1780738922, 1780732513, 1780730313]
for ts in timestamps:
    print(f"{ts}: {datetime.datetime.fromtimestamp(ts, tz=datetime.timezone.utc)}")
