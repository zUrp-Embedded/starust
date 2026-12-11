# The crates of starust

**Date**: 2026-11-30
**Last revised**: 2026-11-30
**Status**: draft — starust is a prototype, version 0.1.0, not published
**Referenced by**: [README.md](../README.md)

starust is nine libraries. Each one pulls in only what it needs: `starmeter`, for instance, does not
depend on `starprep`, and `starstack` works without CUDA. Their names and their split are stable; what
they expose may still change before the first release.

## `starband`

The only form of parallelism in starust: an output cut into bands of whole rows, one per thread.

It exposes the split and its execution, bit-identical for any number of threads.

## `starfits`

Reads and writes the primary image of a FITS file, in pure Rust.

It exposes the decoding (uint16, float32), the header, and the writing.

## `starprep`

Prepares a raw frame: calibration by the dark, the hot pixels and their map, and demosaicing.

It exposes:

- `calibrate`;
- `demosaic`, with Malvar, RCD and bilinear;
- the hot-pixel map, learnt from darks or from lights, and its application, planned once per session
  (`HotPixelPlan`);
- the Bayer geometry (`Layout`, `BayerPattern`).

## `startract`

Detects the stars of a float32 plane: their measurements, sorted by decreasing flux, and their format
`coadd-stars/1`. Its detector is ported from Asterion v0.5.0 (see
[the license](../README.md#license)).

It exposes `detect`, `DetectionOptions`, `Star`, `Plane`, and the writer and the validator of
`coadd-stars/1`.

## `starmatch`

Aligns two lists of stars: the similarity that maps one onto the other, or the reason why none is safe.

It exposes `Aligner`, `Alignment`, `Similarity`, the named refusals, and the guard against the fixed
points of the sensor, which keeps a raw frame from being aligned on its hot pixels.

## `starstack`

Stacks live: raw frames in memory as input, a linear stack as output.

It exposes `Stack` (a session: submitting the frames and reading its state), `StackConfig`, the sigma
rejection, the record, and the GPU path (`--gpu off|auto|cuda`).

## `starmeter`

Measures a linear image: the FWHM of its stars, by fitting an elliptical Gaussian, its background and
its noise.

It exposes `measure` and `Measures`.

## `starsynth`

Builds synthetic raw frames with a known truth (sky, noise, stars, hot pixels), for tests.

It exposes `Scene` and `Mosaic`.

## `starsolve`

Astrometry: solves a list of stars into a WCS solution with SIP. It is a port to Rust of the plate
solver of [Asterion v0.5.0](https://github.com/asterion-solver/asterion) (see
[the license](../README.md#license)). Its verification rule is bit-for-bit identity with the original Java
code, and its deliberate differences from v0.5.0 are documented.

It exposes:

- **the solver and its inputs**: `Solver`, `Options`, `Stars`, `Hints`;
- **its outputs**: `Outcome`, `Solution`, `MatchedStar`, `Stats`, `Wcs`, `Sip`;
- **the typed settings**: `Parity`, `SipOrder`, `Cancellation`;
- **the errors**, as closed enumerations: `OpenError`, `InvalidIndex`, `InvalidSetting`,
  `InvalidStars`;
- **with the `serde` feature**, the configuration in JSON: `OptionsConfig`, `ConfigFormat`,
  `ConfigInterval`, `ConfigPosition`;
- **the constant** `VERSION`.

Its result does not depend on the number of threads: it is bit-identical on 1 thread and on N
threads, on the same machine. Between platforms, the outcome is the same, with possible differences in
the last bit, which come from the libm.

The library uses one thread by default; the `starsolve` binary does not yet (see
[the tools](tools.md#starsolve)).
