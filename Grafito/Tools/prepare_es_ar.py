"""Build a read-only, offline keyboard index from the es_AR pack named by Gboard iOS 2.3.19."""
import argparse
from array import array
import hashlib
import lzma
from pathlib import Path
import re
import sqlite3
import struct
import sys
import unicodedata
from urllib.request import urlopen

import marisa_trie

URL = "https://www.gstatic.com/android/keyboard/dictionarypack/Qin-normal/7x-aeqm72maq6gs1main_es_ar_d3_20180523.dict"
SHA256 = "65d546041a75c292e39373daec8675bfdbc012314a3807523e8e044886b50c7a"


def read_model(package):
    if hashlib.sha256(package).hexdigest() != SHA256:
        raise ValueError("Unexpected es_AR package")
    data = lzma.decompress(package)
    u64 = lambda offset: struct.unpack_from("<Q", data, offset)[0]
    bitmap_size = lambda n: 8 * ((n + 63) // 64)

    def bits(offset, count):
        return "".join(f"{v:08b}"[::-1] for v in data[offset:offset + (count + 7) // 8])[:count]

    def shorts(offset, count):
        values = array("H")
        values.frombytes(data[offset:offset + 2 * count])
        if sys.byteorder != "little":
            values.byteswap()
        return values

    lex = data.index(b"We love Marisa.")
    size = u64(lex - 8)
    trie = marisa_trie.Trie().frombytes(data[lex:lex + size])
    table = lex + size
    assert u64(table + 8) == 3 and u64(table + 16) == len(trie) * 3
    key_ids = memoryview(data)[table + 24:]

    header = data.index(b"compact_lm") + 62
    label_count, long_count = struct.unpack_from("<II", data, header)
    state_count, arc_count, finals = struct.unpack_from("<QQQ", data, header + 26)
    assert finals == 0 and label_count - long_count == 65534
    ctx = header + 50
    futures = ctx + bitmap_size(2 * state_count + 1)
    heads = futures + bitmap_size(state_count + arc_count + 1) + bitmap_size(state_count)
    labels = heads + 2 * (state_count + 1)
    backoff = labels + 2 * arc_count
    scores = backoff + state_count + 1
    short_mask = scores + arc_count + 2
    long_scores = short_mask + bitmap_size(label_count)
    short = bits(short_mask, label_count)
    assert short.count("1") == 65535
    vocabulary = {}
    short_id, long_id = 0, 0
    for external, flag in enumerate(short):
        if flag == "1":
            ident = short_id
            short_id += 1
            if ident == 0:
                continue
            cost = data[scores + ident - 1]
        else:
            ident = 65535 + long_id
            cost = data[long_scores + long_id]
            long_id += 1
        key = int.from_bytes(key_ids[external * 3:external * 3 + 3], "little") - 1
        try:
            word = trie.restore_key(key)
        except UnicodeDecodeError:
            continue
        if word.isalpha() and len(word) <= 36 and cost < 254:
            vocabulary[ident] = (word, cost)

    # A LOUDS run lists children in BFS order. Each deeper context prepends an older word.
    children = bits(ctx, state_count * 2 + 1).split("0")
    contexts = shorts(heads, state_count + 1)
    words = shorts(labels, arc_count)
    boundaries = [m.start() - i for i, m in enumerate(re.finditer("0", bits(futures, state_count + arc_count + 1)))]
    assert len(boundaries) == state_count + 1 and boundaries[-1] == arc_count

    def histories():
        level_one = len(children[1])
        next_child = level_one + 1

        def row(state, recent, older):
            arcs = [(data[scores + i], words[i]) for i in range(boundaries[state], boundaries[state + 1])
                    if words[i] in vocabulary and data[scores + i] < 254]
            payload = b"".join(struct.pack("<HB", label, cost) for cost, label in sorted(arcs))
            return older, recent, data[backoff + state], payload

        for state in range(1, level_one + 1):
            recent = contexts[state]
            child_end = next_child + len(children[state + 1])
            if recent in vocabulary:
                yield row(state, recent, 0)
                for child in range(next_child, child_end):
                    older = contexts[child]
                    if older in vocabulary:
                        yield row(child, recent, older)
            next_child = child_end

    return vocabulary, histories()


def fold(word):
    return "".join(c for c in unicodedata.normalize("NFD", word.lower()) if not unicodedata.combining(c))


def build(package, destination):
    vocab, histories = read_model(package)
    with sqlite3.connect(destination) as db:
        db.executescript("""
          CREATE TABLE words(id INTEGER PRIMARY KEY, word TEXT, folded TEXT, cost INTEGER);
          CREATE TABLE history(older INTEGER, recent INTEGER, penalty INTEGER, arcs BLOB,
                               PRIMARY KEY(older,recent)) WITHOUT ROWID;
          CREATE TABLE edits(form TEXT, id INTEGER, PRIMARY KEY(form,id)) WITHOUT ROWID;
        """)
        db.executemany("INSERT INTO words VALUES (?,?,?,?)",
                       ((i, w, fold(w), c) for i, (w, c) in vocab.items()))
        db.executemany("INSERT INTO history VALUES (?,?,?,?)", histories)
        def deletion_keys():
            for i, (word, cost) in vocab.items():
                if cost <= 190 and 3 <= len(word) <= 22 and word.islower():
                    w = fold(word)
                    for key in {w} | {w[:k] + w[k + 1:] for k in range(len(w))}:
                        yield key, i
        db.executemany("INSERT INTO edits VALUES (?,?)", deletion_keys())
        db.executescript("CREATE INDEX by_word ON words(word,cost); CREATE INDEX by_prefix ON words(folded,cost);")
        print("es_AR:", len(vocab), "words;", db.execute("SELECT count(*) FROM history").fetchone()[0], "contexts")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("destination", type=Path)
    parser.add_argument("--package", type=Path)
    args = parser.parse_args()
    if args.package:
        package = args.package.read_bytes()
    else:
        with urlopen(URL, timeout=60) as response:
            package = response.read()
    temp = args.destination.with_suffix(".tmp")
    temp.unlink(missing_ok=True)
    build(package, temp)
    temp.replace(args.destination)
