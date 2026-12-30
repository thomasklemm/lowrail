"""differences.py SCRIPT: the cases whose result differs between runs/SCRIPT-stable.txt and runs/SCRIPT-base.txt."""
import os, sys

runs = os.path.join(os.path.dirname(os.path.abspath(__file__)), "runs", sys.argv[1])


def lines(version):
    with open(f"{runs}-{version}.txt") as run:
        return run.read().splitlines()


def outcome(line):
    # A missing template's message lists the formats that were searched; only the error counts.
    return line.split("MissingTemplate")[0]


pairs = list(zip(lines("stable"), lines("base"), strict=True))
different = [pair for pair in pairs if outcome(pair[0]) != outcome(pair[1])]
print(f"{len(pairs)} cases, {len(different)} differ")
for stable, base in different:
    print(f"8.1:  {stable[:500]}\nmain: {base[:500]}")
