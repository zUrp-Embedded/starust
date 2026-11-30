# How the figures on the starust page were measured

**Date**: 2026-11-30
**Last revised**: 2026-11-30
**Status**: draft — figures for the showcase, to be re-measured at the first release
**Referenced by**: [9_Assets/zurp.yml](9_Assets/zurp.yml) (the `protocol` link of each measurement)

The [starust page](https://zurp-embedded.github.io/starust/) of the zUrp Embedded site shows five
measurements. This file says how each one was obtained, and what you cannot replay from this
repository.

> **These are not release figures.** They were taken on a prototype of starust, at commit
> `516779d` of the als-app project, on 2026-11-25. The prototype has become faster since: on the same
> machine, stacking `dwarf3-manual` at 8 threads lost 26 to 40 % of its time in the series of
> 2026-11-29. The page keeps the older commit on purpose: it is the only session where starust and
> its reference ran side by side, on the same machine and the same frames. Everything will be
> measured again on the published version.

## Common setup

**Machine.** Intel Core i7-7700HQ (Kaby Lake, 4 cores, 8 threads), a laptop running Linux (kernel
7.0.0-44, `performance` CPU governor). Its RAM size and exact distribution were not recorded in the
report.

**Frames.** The `dwarf3-manual` set: 443 Bayer raw frames of 3,840 × 2,160 pixels (8.3 Mpx), taken
by a DWARF 3, with a master dark and a hot-pixel map. The frames are replayed in a loop. **This set
is not public.**

**Load.** Each program receives frames at 80 % of its own maximum throughput (load factor
k = 0.8), measured the day before. Neither program runs flat out: each runs at the same fraction of
its own capacity.

**Bench.** Nothing else runs on the machine during the campaign, which ran from 23:36Z on
2026-11-24 to 01:10Z on 2026-11-25. There are 300 s of idle before and after, and 60 s of pause
between the two arms. One run per arm: a window of 1,200 s for starust and 1,920.6 s for ALS.

**Energy (RAPL).** The Intel RAPL counters (`package-0` and DRAM domains) are sampled every 0.25 s
during the whole campaign. The energy of a window is the difference of the cumulative counters,
interpolated at the window's bounds. The net energy is that gross energy minus the idle power
(1.14 W for the package, 0.50 W for the DRAM) multiplied by the window's duration.

**Reference.** The reference is not upstream ALS. It is **ALS in Python, as forked by the als-app
project** (main `4b6e9c36`, its virtual environment checked against `516779d`), run with sigma
rejection (`sigma_rejection=1`). The page names it `ALS (Python, als-app fork)`.

**Statistic.** For energy, CPU time and throughput: the total over the window, divided by the
frames received. For latency: the median over all frames.

## Package energy per frame

*On the page: 11.47 J for starust, 14.31 J for the reference, lower is better.*

starust is driven by `rejeu-k`, a replay client: 8 threads, with the hot-pixel map and 3σ
rejection, one frame every 395.87 ms (k = 0.8), for 1,200 s. The window is the lifetime of the
process.

ALS is driven by als-app's file replica (`bench/replay.py`), which copies the frames into the folder
ALS watches, at 1.948 × 0.8 frames per second, with `sigma_rejection=1`. Its window runs from the
first frame that appears to the last closing of its own system log, 1,920.6 s; the copies are
prepared beforehand, outside the window.

The value is the net package energy over the window, divided by the frames received. The energy of
ALS includes that of the file replica, measured separately at 0.16 J per frame: without it, ALS
uses 14.16 J per frame.

## DRAM energy per frame

*On the page: 0.44 J for starust, 0.83 J for the reference, lower is better.*

The same windows and the same method as [package energy](#package-energy-per-frame), on the DRAM
domain of RAPL.

## Frames per second

*On the page: 2.53 frames/s for starust, 1.56 frames/s for the reference, higher is better.*

The frames received, divided by the duration of the window: 3,032 frames in 1,200.5 s for starust,
2,993 frames in 1,920.6 s for ALS.

This is a capacity measured at 80 % load, not a maximum speed. The offered rate comes from each
program's capacity measured the day before (316 ms of service per frame for starust, 0.513 s with
rejection for ALS), multiplied by 0.8. It is therefore not comparable with the stacking throughput
of [docs/performance.md](docs/performance.md), which stacks a whole set as fast as it can, on a later
version.

## Median live latency

*On the page: 320.2 ms for starust, no reference.*

For each frame, `rejeu-k` records the time between its submission and the moment it is in the
stack. The median is taken over the 3,032 frames. p90: 327.7 ms; maximum: 505.8 ms; no frame lost;
the queue never held more than 2 frames.

The latency of ALS was not recorded in this session, so the line has no reference. Measurements of
ALS taken on other days are not used.

## Peak memory

*On the page: 664 MB of resident memory (RSS) for starust, no reference.*

The maximum resident set size recorded by `rejeu-k` during the window.

The memory of ALS was not recorded in this session, so the line has no reference.

## CPU time per frame

*Not on the page.*

The same session also measured CPU time per frame: **2.30 s for starust, 1.67 s for the reference**.
This figure goes against starust and does not mean much on its own, so the page leaves it out:
starust keeps 5.8 of the 8 logical threads busy, ALS 2.6. With hyper-threading in play, one second
of starust's CPU time costs 5.0 J, against 8.6 J for ALS. For a battery, the figure that counts is
the [energy per frame](#package-energy-per-frame).

For starust, it is user + sys time from `/usr/bin/time` over the whole process, file reading
included. For ALS, it is `process_cpu_s` + `children_cpu_s` from its system logs, those closest to
the window's bounds. Both are divided by the frames received.

## What you cannot replay from this repository

These measurements cannot be replayed from this repository alone:

- **the code** measured is the starust prototype in the als-app project, at commit `516779d`, which
  is internal to that project; this repository does not contain it yet;
- **the frames**: the `dwarf3-manual` set is private;
- **the scripts** (`campagne-energie-k.sh`, `energie_k.py`, and the RAPL sampler `rapl_echant.py`)
  live on the bench machine and are not in any repository;
- **the reference** is als-app's fork of ALS, not a published version of ALS.

The figures will be measured again on the published version of starust, with a protocol that can be
replayed.
