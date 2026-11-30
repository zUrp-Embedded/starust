# The exchange formats of starust

**Date**: 2026-11-30
**Last revised**: 2026-11-30
**Status**: draft — starust is a prototype, version 0.1.0, not published
**Referenced by**: [README.md](../README.md)

The tools and the libraries of starust hand their results to one another through a few formats.
Numbers are written as the shortest decimal that reads back to the same binary64.

## `coadd-stars/1`

A list of stars per image, in JSON, with its spec and its conformance vectors. It is written by the
detection (`startract`, and `starstack --stars`) and read by the solver (`starsolve`).

It carries `width`, `height`, `pixel_origin` (`"center-0"`), an optional `date_obs`, and the stars,
by decreasing flux.

## The hot-pixel map

A JSON file, written by `starprep` and read by the stack and by `starmeter`.

## `starmeter/1`

The measurements of an image, written by `starmeter`.

## The stack record

What `starstack` writes alongside the stack: each raw frame, its alignment, its named rejections, and
the timings per stage.

## `starsolve`

### What `starsolve` reads

- a **list of stars** in **`coadd-stars/1`** (above);
- one or more **index files** (`.astx`). `starsolve` does not build them today: it reads those of the
  index builder of [Asterion v0.5.0](https://github.com/asterion-solver/asterion).

### What `starsolve` writes

- `solve`: one JSON line in the **`rusterion-solution/1`** format. It carries the solution (the WCS:
  `crpix`, the CD, the center, the SIP if there is one, `logOdds`), the matched stars, and the
  statistics of the search, `budgetReached` among them. The `crpix` is in `center-0`, and the `CRPIX`
  of the FITS header is `crpix + 1`.
- `bench`: JSON lines in the **`rusterion-bench/1`** format.

**These two format names are provisional**: they keep the `rusterion-` prefix for the time being, and
renaming them is still to be decided before the first release.
