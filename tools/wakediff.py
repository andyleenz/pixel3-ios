#!/usr/bin/env python3
"""wakediff.py SCORES LOG [--secs 7]: which os_log messages (oslog output, numbers and addresses masked) come with
the wakes where the clock was missing and not with those where it was there. SCORES: tools/wakescore.py's output
("wake N HH:MM:SS MARKS"); LOG: tools/oslog/out/oslog's output over the same wakes (the phone's clock ~ the Mac's)."""
import argparse, collections, re


def sec(t):
    h, m, s = map(int, t.split(':'))
    return h * 3600 + m * 60 + s


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('scores')
    ap.add_argument('log')
    ap.add_argument('--secs', type=int, default=7)
    o = ap.parse_args()
    wakes = {}
    for l in open(o.scores):
        m = re.match(r'wake (\d+) (\d\d:\d\d:\d\d) (\S+)', l)
        if m and m.group(3).split('/')[-1] not in ('off', 'nosnap'):
            wakes[int(m.group(1))] = (sec(m.group(2)), m.group(3).split('/')[-1][0] == 'C')
    msgs = collections.defaultdict(set)
    for l in open(o.log, errors='replace'):
        m = re.match(r'\w+ +\d+ (\d\d:\d\d:\d\d) \S+ \S+\[\d+\][^:]*: (.*)', l)
        if not m:
            continue
        t = sec(m.group(1))
        text = re.sub(r'0x[0-9a-fA-F]+|[0-9A-F]{8}-[0-9A-F-]{27}|\d+(\.\d+)?', '#', m.group(2))[:170]
        for w, (s, _) in wakes.items():
            if 0 <= t - s <= o.secs:
                msgs[w].add(text)
    good = [w for w, (_, c) in wakes.items() if c and msgs[w]]
    bad = [w for w, (_, c) in wakes.items() if not c and msgs[w]]
    print('wakes with log lines: good %s, bad %s' % (good, bad))
    if not good or not bad:
        return
    for name, a, b in (('every bad wake, no good one', bad, good), ('every good wake, no bad one', good, bad)):
        only = set.intersection(*[msgs[w] for w in a]) - set.union(*[msgs[w] for w in b])
        print('== in %s (%d):' % (name, len(only)))
        for x in sorted(only):
            print('  ', x)


if __name__ == '__main__':
    main()
