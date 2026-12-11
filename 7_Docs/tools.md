# The command-line tools of starust

**Date**: 2026-11-30
**Last revised**: 2026-11-30
**Status**: draft — starust is a prototype, version 0.1.0, not published; the exact list of options may still change
**Referenced by**: [README.md](../README.md)

starust has five command-line tools: `starstack`, `starprep`, `startract`, `starmeter` and
`starsolve`. **The exact list of their options is provisional**: it may still change before the first
release.

## What the tools share

- `--help` and `--version`;
- `--config`, a configuration in JSON;
- the exit codes 0 (success), 1 (the work failed) and 2 (usage error);
- the most sober defaults: one thread, and, for what changes the result, the best mechanism measured
  (RCD for demosaicing).

`starsolve` does not follow this model fully yet: see [below](#starsolve).

## `starstack`

Replays a folder of raw FITS frames into the stack, and writes the stack and its record.

Main options:

- `--dark`, `--hot-pixels`, `--demosaic`;
- `--registration`, `--reject-sigma`;
- `--threads`, `--gpu`;
- `--stars`, which writes the star lists in `coadd-stars/1`;
- `--record`;
- `--cadence`: the live replay, at a given cadence;
- `--transforms`;
- `--config`.

## `starprep`

Builds the hot-pixel map of a sensor, from a folder of darks or of lights.

Main options: `--source`, `--deviation`, `--fraction`, `--threads`, `--output`.

## `startract`

Reads a FITS image and writes the list of its stars in `coadd-stars/1`.

Its main options are those of the detection.

## `starmeter`

Reads a FITS image, including a colour raw frame demosaiced after its hot-pixel map has been applied,
and writes its measurements in `starmeter/1`.

Main options: `--demosaic`, `--hot-pixels`.

## `starsolve`

Solves a list of stars. The binary `starsolve` comes from the package `starsolve-cli`. The first line
of its help says: "starsolve: the plate solver of Asterion v0.5.0, ported to Rust, on lists of stars".

### Commands

- `starsolve solve [OPTIONS] --index FILE... LIST`: solves a list of stars and writes its solution in
  JSON, on one line, to the standard output.
- `starsolve bench [OPTIONS] --index FILE... [--warmup S] [--repeat R] LIST...`, or `--arms FILE`:
  solves lists in a loop within a single process, and writes, as JSON lines, the timings, the CPU, the
  memory and the result of each list. It is a measuring tool.
- `starsolve --help`, `starsolve --version`.

### Main options

| option | |
|---|---|
| `--index FILE` | an index file (`.astx`), at least one; repeatable |
| `--ra DEG`, `--dec DEG`, `--radius DEG` | restrict the search to a cone around a center (radius 10° by default) |
| `--min-scale`, `--max-scale ARCSEC` | the range of the image scale, in arcseconds per pixel |
| `--min-fov`, `--max-fov DEG` | the range of the width of the field of view |
| `--no-blind-fallback` | no blind solve when the solve with the hints fails |
| `--no-image-hints` | the hints of the image don't start the search |
| `--timeout S` | the time after which a solve gives up (30 s by default) |
| `--epoch YEAR` | the date of the observation, as a Julian year (else the `date_obs` of the list) |
| `--pixel-size MICRONS` | the pixel size, binning included, for the focal length |
| `--threads N` | the threads of the solver; the result doesn't depend on it |
| `--sip-order auto\|N` | the order of the SIP distortion polynomials (auto by default) |
| `--max-quad-stars N` | the stars which build quads, 4 to 512 (100 by default) |
| `--code-tolerance X` | the tolerance of the quad codes (0.01 by default) |
| `--quad-budget N`, `--verification-budget N` | a budget of the search, counted the same on every machine and thread count |
| `--parity both\|normal\|flipped` | the handedness of the image (both by default) |

### What is provisional

The `starsolve` binary does not follow the common model of the starust tools yet, and this will change
before the first release:

- **`--threads`**: the binary uses the parallelism of the machine by default, whereas the library uses
  one thread. The common model sets one thread by default.
- **`--config`, `--output` and `--record`** are not applied to the binary yet.
- **The names of its output formats**, `rusterion-solution/1` and `rusterion-bench/1`, are kept for the
  time being; renaming them is still to be decided (see [the formats](formats.md#what-starsolve-writes)).

### Exit codes

0 when the program completes, an image that was not solved included; 1 on failure; 2 for a wrong call.

### Inputs and outputs

See [the formats](formats.md#starsolve).
