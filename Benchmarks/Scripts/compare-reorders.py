import json
import statistics
import sys
from pathlib import Path

directory = Path(sys.argv[1])

def read(name):
    tasks = json.loads((directory / f"{name}.json").read_text())["tasks"]
    return {
        task["title"]: {
            size: statistics.median(seconds * 1e6 + attoseconds / 1e12
                                    for seconds, attoseconds in samples)
            for size, samples in task["results"].items()
        }
        for task in tasks
    }

baseline = read("baseline")
candidate = read("candidate")
assert baseline.keys() == candidate.keys(), "Benchmark task lists differ"

print("## Apple silicon comparison")
print()
print("| Records | Matched tasks | Median candidate / baseline |")
print("| ---: | ---: | ---: |")
for size in ("64", "1024", "32768"):
    ratios = [candidate[task][size] / baseline[task][size]
              for task in baseline if size in baseline[task] and size in candidate[task]
              and baseline[task][size] > 0]
    print(f"| {size} | {len(ratios)} | {statistics.median(ratios):.3f} |")

print()
print("Median time in µs. Positive changes are slower.")
print()
print("| Task | Records | Baseline | Candidate | Change |")
print("| --- | ---: | ---: | ---: | ---: |")
for task in baseline:
    for size in ("64", "1024", "32768"):
        if size not in baseline[task] or size not in candidate[task]:
            continue
        before, after = baseline[task][size], candidate[task][size]
        if before:
            print(f"| `{task}` | {size} | {before:.3f} | {after:.3f} | {after / before - 1:+.1%} |")
