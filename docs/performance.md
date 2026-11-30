# The speed of starust: provisional figures

**Date**: 2026-11-30
**Last revised**: 2026-11-30
**Status**: draft — provisional figures, to be re-measured on the published version
**Referenced by**: [README.md](../README.md)

> **Every figure on this page is provisional.** They were measured on the development version of
> starust, before its first release, and they will be re-measured on the published version. Each one
> carries its date of measurement.

## The frame sets

| set | raw frames | size | sensor |
|---|---|---|---|
| `dwarf3-manual` | 443 | 3840 × 2160 (8.3 Mpx), Bayer | DWARF 3 |
| `m42-a` | 326 | Bayer | — |
| `m101_30` | 30 | 3008 × 3008 (9.0 Mpx), Bayer | IMX533 |

Unless stated otherwise, the stack uses the hot-pixel map, bicubic registration and sigma rejection at
3σ.

## The whole stack, on the CPU

*Measured on 2026-11-29. Provisional, to be re-measured on the published version.*

The measurement is the wall-clock time of the whole stack of a set: reading, preparation, detection,
alignment, registration, accumulation and rejection. Each stack is byte-for-byte identical to that of
the reference version it was compared with.

| machine | threads | set | demosaicing | time |
|---|---|---|---|---|
| Intel i7-7700HQ | 8 | `dwarf3-manual` | Malvar | 47.3 s |
| Intel i7-7700HQ | 8 | `dwarf3-manual` | RCD | 66.4 s |
| Intel i7-7700HQ | 1 | `dwarf3-manual` | RCD | 196.0 s (a single run) |
| Intel i7-7700HQ | 8 | `m42-a` | Malvar | 42.3 s |
| AMD Ryzen 5 2600 | 1 | `m101_30` | Malvar | 11.43 s |
| AMD Ryzen 5 2600 | 1 | `m101_30` | RCD | 14.96 s |
| Raspberry Pi 5 | 4 | `dwarf3-manual` | Malvar | 151.9 s |

On the Raspberry Pi 5, the spread of the timings at 4 threads reaches 24 %; its cause, the cache, is
being measured.

**Throughput** (2026-11-29): on the i7 with 8 threads, `dwarf3-manual` in Malvar gives 443 frames in
47.3 s, that is **9.4 frames per second**.

**Memory** (2026-11-29): the peak memory on the i7 is 0.65 to 0.71 GB.

## Compared with ALS, in Python

*Provisional, to be re-measured on the published version.* The measurements of ALS do not date from
the same day, and the conditions are not identical. The result is not bit-identical, since the
algorithms are not the same.

- **Throughput**: on the i7, on `dwarf3-manual` with rejection, ALS takes 0.513 s per frame, about 1.9
  frames per second (measured 2026-11-24). starust gives 9.4 on the same machine and the same set
  (measured 2026-11-29, above): **about 5 times as many**, as an order of magnitude.
- **Live latency**, at 80 % of the maximum throughput on the i7: 0.32 s per frame for starust, against
  1.67 s for ALS (measured 2026-11-24, on an earlier version of starust; its latency has gone down
  since).

## Live stacking, and endurance

*Provisional, to be re-measured on the published version.*

- **The cadence held** (measured 2026-11-24 to 2026-11-26, on an earlier version): at 90 % of its
  maximum throughput, the stack holds without loss or drift on the i7, on the Raspberry Pi 5 with 4
  threads, and on the Apple M1 up to 100 %. ALS gives way at 90 % on the i7.
- **Endurance on the Raspberry Pi 5** (measured 2026-11-29): 2 hours at 70 % of the throughput, that is
  9,228 raw frames of `dwarf3-manual`, without loss. Over the 2 hours, the median latency goes from 380
  to 382 ms, the drift is +0.047 ms/min, and the memory goes from 641 to 647 MB.

## The GPU, with CUDA

*Provisional, to be re-measured on the published version.* Each result is bit-identical to the CPU
stack. Set `m101_30`, Malvar demosaicing, whole stack.

| machine | threads | measured | CPU only | with CUDA |
|---|---|---|---|---|
| AMD Ryzen 5 2600 + GTX 1070 | 1 | 2026-11-29 | 11.36 s | **4.68 s** (−59 %) |
| Intel Ultra 7 265H + RTX PRO 500 Blackwell | 8 | 2026-11-30 (CPU under load, indicative) | 3.37 s | **2.06 s** (−39 %) |

With several threads, the card waits for the CPU, which limits the gain. The GTX 1050M is bit-exact
too; its measurement of the whole chain is in progress.

## The GPU, with Metal

Metal, on the Apple M1, is a prototype: it returns the same stack as the CPU, to the bit. It has no
published figure yet.
