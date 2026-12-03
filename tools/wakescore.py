#!/usr/bin/env python3
"""wakescore.py OUTPREFIX [--wakes 8] [--at 6[,S...]]: on a phone in a bluesh session, wake the lock screen WAKES
times (power key; waits for the display to go dark first) and snap AT seconds after each press. Each snap is scored:
C clock, D date, W world-clock widget (bright text over the wallpaper in that box; iPhone X layout, 540x1080 snaps).
Snaps: OUTPREFIX-W-S.png. Prints one line per wake with its wall-clock time, and a summary.
Snaps earlier than ~5 s land in the wake fade-in (lk45, 2026-12-03)."""
import argparse, os, subprocess, sys, time
import numpy as np
from PIL import Image

BLUESH = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'bluesh.py')


def bluesh(*a):
    return subprocess.run([sys.executable, BLUESH, *a], capture_output=True, text=True)


def gray(p):
    return np.asarray(Image.open(p).convert('L'), dtype=float)


def score(a):
    if a.max() < 8:
        return 'off'
    def lit(rows, cols):
        return a[rows, cols].max() - a[rows, 470:530].mean() > 60
    return ''.join(c if ok else '-' for c, ok in (
        ('C', lit(slice(180, 290), slice(90, 450))),
        ('D', lit(slice(125, 165), slice(100, 440))),
        ('W', lit(slice(330, 410), slice(40, 250)))))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('out')
    ap.add_argument('--wakes', type=int, default=8)
    ap.add_argument('--at', default='6')
    o = ap.parse_args()
    at = [float(x) for x in o.at.split(',')]
    last = []
    for w in range(1, o.wakes + 1):
        probe = o.out + '-probe.png'
        bluesh('snap', probe)
        if os.path.exists(probe) and gray(probe).max() >= 8:
            time.sleep(9)                       # (dark ~8 s after the last press)
        bluesh('touch', 'key,power')
        t0 = time.time()
        marks = []
        for s in at:
            time.sleep(max(0, s - (time.time() - t0)))
            p = '%s-%d-%g.png' % (o.out, w, s)
            bluesh('snap', p)
            marks.append(score(gray(p)) if os.path.exists(p) else 'nosnap')
        last.append(marks[-1])
        print('wake %d %s %s' % (w, time.strftime('%H:%M:%S', time.localtime(t0)), '/'.join(marks)), flush=True)
        time.sleep(6)
    lit = [m for m in last if m not in ('off', 'nosnap')]
    print('wakescore: clock %d, date %d, widget %d of %d lit' % (
        sum(m[0] == 'C' for m in lit), sum(m[1] == 'D' for m in lit), sum(m[2] == 'W' for m in lit), len(lit)))


if __name__ == '__main__':
    main()
