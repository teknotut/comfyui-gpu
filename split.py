"""Move the files of a tree into N parts of similar size (largest first), keeping their paths."""
import os
import sys

src, dst, n = sys.argv[1], sys.argv[2], int(sys.argv[3])
files = []
for root, _, names in os.walk(src):
    for name in names:
        p = os.path.join(root, name)
        files.append((os.lstat(p).st_size, os.path.relpath(p, src)))
sizes = [0] * n
for size, rel in sorted(files, reverse=True):
    i = sizes.index(min(sizes))
    sizes[i] += size
    target = os.path.join(dst, str(i), rel)
    os.makedirs(os.path.dirname(target), exist_ok=True)
    os.rename(os.path.join(src, rel), target)
print("parts (MB):", [s // 2**20 for s in sizes])
