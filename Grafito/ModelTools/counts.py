"""Create the small, local word and phrase tables from a UD CoNLL-U training split."""
from collections import Counter
from pathlib import Path
import re
import sys

words = Counter()
pairs = Counter()
for line in Path(sys.argv[1]).read_text().splitlines():
    if not line.startswith("# text = "):
        continue
    tokens = re.findall(r"[^\W\d_]+(?:['’][^\W\d_]+)*|[^\w\s]", line[9:].lower())
    words.update(t for t in tokens if t[0].isalpha())
    pairs.update((a,b) for a,b in zip(tokens,tokens[1:]) if a[0].isalpha() and b[0].isalpha())
with Path(sys.argv[2]).open("w") as out:
    for term, n in words.most_common(10000):
        print(term,n,sep="\t",file=out)
    for (a,b), n in pairs.most_common(16000):
        if n >= 2:
            print(a,b,n,sep="\t",file=out)
