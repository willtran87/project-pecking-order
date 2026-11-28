"""Re-derive fast/medium/slow tags in tests/test_tags.json from the per-test
durations of a full run (shard-summary.json files under the run's output dir).

usage: python tools/update_test_speed_tags.py output/tests-full3
Thresholds: fast < 10 s, medium 10-30 s, slow >= 30 s.
"""
import glob
import json
import os
import sys

run_dir = sys.argv[1]
durations = {}
for summary in glob.glob(os.path.join(run_dir, '**', 'shard-summary.json'), recursive=True):
    for row in json.load(open(summary, encoding='utf-8-sig')).get('results', []):
        durations[os.path.basename(row['test'])] = float(row.get('duration_seconds', 0))
path = 'tests/test_tags.json'
data = json.load(open(path, encoding='utf-8'))
changed = 0
for test, seconds in durations.items():
    speed = 'fast' if seconds < 10 else 'medium' if seconds < 30 else 'slow'
    tags = list(data['tests'].get(test, data['default']))
    others = [t for t in tags if t not in ('fast', 'medium', 'slow')]
    new = [speed] + others
    if new != tags:
        changed += 1
    data['tests'][test] = new
data['tests'] = dict(sorted(data['tests'].items()))
open(path, 'w', encoding='utf-8', newline='\n').write(json.dumps(data, indent=1) + '\n')
print('timed %d tests, retagged %d' % (len(durations), changed))
