<!-- zurp-readme-header:begin — paste this block once, never again: the poster and the badges update themselves at each build of the site — do not edit it -->
<div align="center">

<a href="https://zurp-embedded.github.io/starust/"><img src="9_Assets/starust.webp" alt="zUrp Embedded product poster" width="420"></a>

![status](https://img.shields.io/endpoint?url=https%3A%2F%2Fzurp-embedded.github.io%2Fbrand%2Fstatus%2Fstarust.json)
![software licence](https://zurp-embedded.github.io/brand/badges/starust/software.svg)
![hardware licence](https://zurp-embedded.github.io/brand/badges/starust/hardware.svg)

</div>

<!-- zurp-readme-header:end -->

# starust

> **starust is a prototype, version 0.1.0, not published yet.** This page describes it as it stands;
> the speed figures are provisional, and the install commands below do not work yet.

**starust is a Rust toolkit for astrophotography, from the camera's raw FITS frame to the linear
stack.** It prepares the raw frames (dark, hot pixels, demosaicing), detects and measures the stars,
aligns and stacks live, during the session, and solves the astrometry. Each stage is an independent
library, and five command-line tools drive them. **Its ground rule is the bit**: the same computation
returns exactly the same bits on 1 thread as on N threads, on the portable path as on the vectorized
paths (SSE4.1, AVX2, NEON), and on the CPU as on the GPU (CUDA today; Metal in progress). It aims at
speed on consumer hardware, from the Raspberry Pi 5 to a PC with an NVIDIA card, and it is proven on
real machines: Intel and AMD x86, Apple M1, Raspberry Pi 5, and NVIDIA cards.

## The crates

| crate | what it does |
|---|---|
| `starband` | the only form of parallelism: an output cut into bands of whole rows, one per thread, bit-identical for any number of threads |
| `starfits` | reads and writes the primary image of a FITS file, in pure Rust (uint16, float32, the header) |
| `starprep` | prepares a raw frame: dark calibration, hot pixels and their map, demosaicing (Malvar, RCD, bilinear) |
| `startract` | detects the stars of a float32 plane: their measurements, sorted by decreasing flux, in the `coadd-stars/1` format |
| `starmatch` | aligns two star lists: the similarity that maps one onto the other, or the reason why none is safe |
| `starstack` | stacks live: raw frames in memory as input, a linear stack as output |
| `starmeter` | measures a linear image: the FWHM of its stars by fitting an elliptical Gaussian, its background and its noise |
| `starsynth` | builds synthetic raw frames with a known truth (sky, noise, stars, hot pixels), for tests |
| `starsolve` | astrometry: solves a list of stars into a WCS solution with SIP |

What each crate exposes: [docs/crates.md](docs/crates.md).

## The command-line tools

| tool | what it does |
|---|---|
| `starstack` | replays a folder of raw FITS frames into the stack, live at a given cadence if asked, and writes the stack and its record |
| `starprep` | builds the hot-pixel map of a sensor, from a folder of darks or of lights |
| `startract` | reads a FITS image and writes the list of its stars in `coadd-stars/1` |
| `starmeter` | reads a FITS image, a demosaiced colour raw frame included, and writes its measurements in `starmeter/1` |
| `starsolve` | solves a list of stars (`starsolve solve`), or times solves in a loop (`starsolve bench`) |

The tools share the same shape: `--help`, `--version`, `--config` (JSON), and the exit codes 0
(success), 1 (the work failed) and 2 (usage error). Their defaults are the most sober: one thread, and,
for what changes the result, the best mechanism measured (RCD for demosaicing). `starsolve` does not
follow this model fully yet. Its options, and the exact list of options of every tool, are
provisional: [docs/tools.md](docs/tools.md).

## The exchange formats

- **`coadd-stars/1`**: a list of stars per image, in JSON, with its spec and its conformance vectors,
  written by the detection and read by the solver.
- **The hot-pixel map**: a JSON file, written by `starprep` and read by the stack and by `starmeter`.
- **`starmeter/1`**: the measurements of an image.
- **The stack record**: each raw frame, its alignment, its named rejections, the timings per stage.
- **`rusterion-solution/1`** and **`rusterion-bench/1`**: what `starsolve` writes. These names are
  provisional.

Numbers are written as the shortest decimal that reads back to the same binary64. Details:
[docs/formats.md](docs/formats.md).

## What sets starust apart

- **The same result to the bit, wherever it is proven.** Any faster variant that is not bit-exact is
  measured apart, with its gap quantified, and does not go into the tools.
- **Speed, routine by routine.** Each routine aims at its floor: vectorization, paths chosen at run
  time, GPU. For instance, on an Intel i7-7700HQ with 8 threads, the whole stack of 443 raw frames of
  8.3 Mpx, demosaiced with Malvar, runs at 9.4 frames per second (measured 2026-11-29), about 5 times the throughput of ALS in
  Python on the same machine and the same frames (ALS measured 2026-11-24). *Provisional figures, to be
  re-measured on the published version.*
- **Live.** The stack receives the raw frames as the session goes, at a cadence, with a measured
  latency. At 90 % of its maximum throughput it holds without loss or drift, a Raspberry Pi 5
  included (measured 2026-11-24 to 2026-11-26, on an earlier version). *Provisional, to be re-measured
  on the published version.*
- **A measured quality.** The stack, the FWHM and the noise are compared with Siril and with ALS. A
  guard against the fixed points of the sensor keeps a raw frame from being aligned on its hot pixels.
- **Independent building blocks.** A library pulls in only what it needs: `starmeter` does not depend
  on `starprep`, and `starstack` works without CUDA.

All the figures, with their dates and conditions: [docs/performance.md](docs/performance.md).

## Platforms

| platform | status |
|---|---|
| Linux x86_64 | proven (i7 Kaby Lake), CUDA included (GTX 1050M) |
| Windows x86_64 (MSVC, gnullvm) | proven (Ryzen Zen+, Ultra 7 Lion Cove), CUDA included (GTX 1070, Blackwell). The windows-gnu target is excluded: it does not hold the bit |
| macOS ARM64 | proven (M1). Metal is a prototype, bit-exact |
| Linux ARM64 (Raspberry Pi 5) | proven. A binary optimized for the Pi is planned |
| Windows ARM64 | planned, experimental and not validated |
| macOS x86 | not supported |

AMD graphics cards are not supported.

## Status

- **A prototype being finished**, version 0.1.0, not published. The common model of the crates, the
  documentation of every public item, and the absence of panics from the public API are being checked
  by a conformance test.
- **Next**: the rendering (stretching, colour, display output), once the stack is finished.
- **Still provisional**: the speed figures (to be re-measured on the published version) and the exact
  list of options. The names of the crates and their split are stable.

## Installation

> **These commands do not work yet**: starust is not published, and the repository URL below is a
> placeholder. They show the form installation will take.

A library, from the git repository:

```sh
cargo add --git https://github.com/zUrp-Embedded/starust-foo starstack
```

or, in `Cargo.toml`:

```toml
[dependencies]
starstack = { git = "https://github.com/zUrp-Embedded/starust-foo" }
```

The same form applies to each of the nine crates (`starband`, `starfits`, `starprep`, `startract`,
`starmatch`, `starstack`, `starmeter`, `starsynth`, `starsolve`).

The `starsolve` command-line tool, from its package `starsolve-cli`:

```sh
cargo install --git https://github.com/zUrp-Embedded/starust-foo starsolve-cli
```

This draft does not give the install commands of the other four tools yet.

## License

starust is licensed under the **GNU General Public License, version 3 or any later version**
(GPL-3.0-or-later). This one license covers the whole project, every crate included.

`starsolve` is a port to Rust of the plate solver of
[Asterion v0.5.0](https://github.com/asterion-solver/asterion), and the star detector of `startract`
is ported from the same Asterion v0.5.0. This code was originally licensed under the Apache License
2.0, and it is integrated into starust under GPL-3.0-or-later: the Apache License 2.0 is compatible
with the GPLv3 according to the Free Software Foundation. As section 4 of the Apache License 2.0
requires, the ported code keeps its copyright notices and its attribution to Asterion, a copy of the
Apache License 2.0, and the statement that its files were modified, in a `NOTICE` file and a
`LICENSE-Apache-2.0.txt` file in each crate concerned.

## Documentation

- [docs/crates.md](docs/crates.md): the nine crates and what they expose.
- [docs/tools.md](docs/tools.md): the five command-line tools and their options.
- [docs/formats.md](docs/formats.md): the exchange formats.
- [docs/performance.md](docs/performance.md): the speed and memory figures, with their dates.

<!-- zurp-readme-footer:begin — paste this block once, at the end of the README, never again: the plate and the signature update themselves at each build of the site — do not edit it -->
<p align="center"><a href="https://zurp-embedded.github.io/"><img src="https://zurp-embedded.github.io/brand/zurp-plate.webp" alt="zUrp Embedded corporate logotype" width="400"></a></p>

<p align="center"><img src="https://zurp-embedded.github.io/brand/signature.png" alt="zUrp Embedded signature" width="400"></p>

<p align="center"><a href="https://zurp-embedded.github.io/">Website</a> · <a href="https://github.com/zUrp-Embedded">GitHub organisation</a></p>
<!-- zurp-readme-footer:end -->
