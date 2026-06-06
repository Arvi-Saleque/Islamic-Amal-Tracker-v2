import io

with io.open('logcat.txt', 'r', encoding='utf-16', errors='ignore') as f:
    for line in f:
        if 'auth' in line.lower() or 'repair' in line.lower() or 'exception' in line.lower() or 'fail' in line.lower():
            print(line.strip())
