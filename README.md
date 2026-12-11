<!-- zurp-readme-header:begin — paste this block once, never again: the poster and the badges update themselves at each build of the site — do not edit it -->
<div align="center">

<a href="https://zurp-embedded.github.io/starust/"><img src="9_Assets/starust.webp" alt="zUrp Embedded product poster" width="420"></a>

![status](https://img.shields.io/endpoint?url=https%3A%2F%2Fzurp-embedded.github.io%2Fbrand%2Fstatus%2Fstarust.json)
![software licence](https://zurp-embedded.github.io/brand/badges/starust/software.svg)
![hardware licence](https://zurp-embedded.github.io/brand/badges/starust/hardware.svg)

</div>

<!-- zurp-readme-header:end -->

<h1 align="center">starust</h1>

<p align="center"><strong><em>The same result, to the bit.</em></strong></p>

<p align="center"><a href="https://zurp-embedded.github.io/starust/">Website</a> · <a href="7_Docs/">Documentation</a> · <a href="https://github.com/zUrp-Embedded/starust/releases">Releases</a> · <a href="https://github.com/zUrp-Embedded">zUrp Embedded</a></p>

<p align="center"><strong>Work in progress — do not build yet</strong></p>

<p align="center"><strong>Français</strong> · <a href="#why-starust"><strong>English below</strong></a></p>

---

## Pourquoi starust ?

**starust est une boîte à outils en Rust pour l'astrophotographie, de la brute FITS de la caméra à
la pile linéaire.** Elle prépare les brutes (dark, pixels chauds, dématriçage), détecte et mesure les
étoiles, aligne et empile en direct, pendant la session, et résout l'astrométrie. Chaque étape est une
bibliothèque indépendante, et cinq outils en ligne de commande les pilotent.

- **Le même résultat au bit, partout où nous l'avons prouvé.** Un même calcul rend exactement les
  mêmes bits à 1 fil comme à N fils, sur le chemin portable comme sur les chemins vectorisés (SSE4.1,
  AVX2, NEON), et sur le CPU comme sur le GPU (CUDA, et Metal en cours). Toute variante plus rapide
  qui n'est pas au bit est mesurée à part, avec son écart chiffré, et n'entre pas dans les outils.
- **La vitesse, routine par routine.** Chaque routine vise son plancher : vectorisation, chemins
  choisis à l'exécution, GPU. Par exemple, sur un Intel i7-7700HQ à 8 fils, la pile complète de
  443 brutes de 8,3 Mpx, dématricées par Malvar, tourne à 9,4 brutes par seconde (mesuré le
  2026-11-29), environ 5 fois le débit d'ALS en Python sur la même machine et les mêmes brutes (ALS
  mesuré le 2026-11-24). *Chiffres provisoires, à remesurer sur la version publiée.*
- **Le direct.** La pile reçoit les brutes au fil de la session, à une cadence, avec une latence
  mesurée. À 90 % de son débit maximal, elle tient sans perte ni dérive, Raspberry Pi 5 compris
  (mesuré du 2026-11-24 au 2026-11-26, sur une version antérieure). *Provisoire, à remesurer sur la
  version publiée.*
- **Une qualité mesurée.** Nous comparons la pile, la FWHM et le bruit à Siril et à ALS. Une garde
  contre les points fixes du capteur empêche d'aligner une brute sur ses pixels chauds.
- **Des briques indépendantes.** Une bibliothèque ne tire que ce dont elle a besoin : `starmeter` ne
  dépend pas de `starprep`, et `starstack` fonctionne sans CUDA.

Tous les chiffres, avec leurs dates et leurs conditions : [7_Docs/performance.md](7_Docs/performance.md)
(en anglais).

## En bref

- **Neuf bibliothèques** (crates) et **cinq outils** en ligne de commande, en Rust.
- **La règle du bit** : le même résultat quels que soient le nombre de fils, le chemin vectorisé et
  le processeur, CPU ou GPU.
- **Prouvée sur des machines réelles** : x86 Intel et AMD, Apple M1, Raspberry Pi 5, et cartes
  NVIDIA.
- **Licence** : GPL-3.0-or-later.

| plateforme | état |
|---|---|
| Linux x86_64 | prouvée (i7 Kaby Lake), CUDA compris (GTX 1050M) |
| Windows x86_64 (MSVC, gnullvm) | prouvée (Ryzen Zen+, Ultra 7 Lion Cove), CUDA compris (GTX 1070, Blackwell). La cible windows-gnu est exclue : elle ne tient pas le bit |
| macOS ARM64 | prouvée (M1). Metal est un prototype, au bit |
| Linux ARM64 (Raspberry Pi 5) | prouvée. Un binaire optimisé pour le Pi est prévu |
| Windows ARM64 | prévue, expérimentale et non validée |
| macOS x86 | non prise en charge |

Les cartes graphiques AMD ne sont pas prises en charge.

## Logiciel

### Les bibliothèques

| crate | ce qu'elle fait |
|---|---|
| `starband` | la seule forme de parallélisme : une sortie découpée en bandes de lignes entières, une par fil, identique au bit pour tout nombre de fils |
| `starfits` | lit et écrit l'image primaire d'un fichier FITS, en Rust pur (uint16, float32, l'en-tête) |
| `starprep` | prépare une brute : calibration par le dark, pixels chauds et leur carte, dématriçage (Malvar, RCD, bilinéaire) |
| `startract` | détecte les étoiles d'un plan float32 : leurs mesures, triées par flux décroissant, au format `coadd-stars/1` |
| `starmatch` | aligne deux listes d'étoiles : la similitude qui envoie l'une sur l'autre, ou la raison pour laquelle aucune n'est sûre |
| `starstack` | empile en direct : des brutes en mémoire en entrée, une pile linéaire en sortie |
| `starmeter` | mesure une image linéaire : la FWHM de ses étoiles par l'ajustement d'une gaussienne elliptique, son fond et son bruit |
| `starsynth` | fabrique des brutes synthétiques à vérité connue (ciel, bruit, étoiles, pixels chauds), pour les tests |
| `starsolve` | l'astrométrie : résout une liste d'étoiles en une solution WCS avec SIP |

Ce qu'expose chaque crate : [7_Docs/crates.md](7_Docs/crates.md) (en anglais).

### Les outils en ligne de commande

| outil | ce qu'il fait |
|---|---|
| `starstack` | rejoue un dossier de brutes FITS dans la pile, en direct à une cadence donnée si on le demande, et écrit la pile et son relevé |
| `starprep` | construit la carte des pixels chauds d'un capteur, depuis un dossier de darks ou de lights |
| `startract` | lit une image FITS et écrit la liste de ses étoiles en `coadd-stars/1` |
| `starmeter` | lit une image FITS, brute couleur dématricée comprise, et écrit ses mesures en `starmeter/1` |
| `starsolve` | résout une liste d'étoiles (`starsolve solve`), ou chronomètre des résolutions en boucle (`starsolve bench`) |

Les outils partagent la même forme : `--help`, `--version`, `--config` (JSON), et les codes de sortie
0 (succès), 1 (échec du travail) et 2 (erreur d'usage). Leurs défauts sont les plus sobres : un fil,
et, pour ce qui change le résultat, le meilleur mécanisme mesuré (RCD pour le dématriçage).
`starsolve` ne suit pas encore entièrement ce modèle. Ses options, et la liste exacte des options de
chaque outil, sont provisoires : [7_Docs/tools.md](7_Docs/tools.md) (en anglais).

### Les formats d'échange

- **`coadd-stars/1`** : une liste d'étoiles par image, en JSON, avec sa spec et ses vecteurs de
  conformité, écrite par la détection et lue par le solveur.
- **La carte des pixels chauds** : un fichier JSON, écrit par `starprep` et lu par la pile et par
  `starmeter`.
- **`starmeter/1`** : les mesures d'une image.
- **Le relevé de la pile** : chaque brute, son alignement, ses refus nommés, les temps par étage.
- **`rusterion-solution/1`** et **`rusterion-bench/1`** : ce qu'écrit `starsolve`. Ces noms sont
  provisoires.

Les nombres s'écrivent au plus court décimal qui se relit au même binary64. Le détail :
[7_Docs/formats.md](7_Docs/formats.md) (en anglais).

## Installation

> **Ces commandes ne marchent pas encore** : starust n'est pas publiée, et l'adresse du dépôt
> ci-dessous est provisoire. Elles montrent la forme que prendra l'installation.

Une bibliothèque, depuis le dépôt git :

```sh
cargo add --git https://github.com/zUrp-Embedded/starust-foo starstack
```

ou, dans `Cargo.toml` :

```toml
[dependencies]
starstack = { git = "https://github.com/zUrp-Embedded/starust-foo" }
```

La même forme vaut pour chacune des neuf crates (`starband`, `starfits`, `starprep`, `startract`,
`starmatch`, `starstack`, `starmeter`, `starsynth`, `starsolve`).

L'outil en ligne de commande `starsolve`, depuis son paquet `starsolve-cli` :

```sh
cargo install --git https://github.com/zUrp-Embedded/starust-foo starsolve-cli
```

Les commandes d'installation des quatre autres outils ne sont pas encore écrites ici.

## La documentation

La documentation est dans [7_Docs/](7_Docs/), en anglais :

- [7_Docs/crates.md](7_Docs/crates.md) : les neuf crates et ce qu'elles exposent.
- [7_Docs/tools.md](7_Docs/tools.md) : les cinq outils en ligne de commande et leurs options.
- [7_Docs/formats.md](7_Docs/formats.md) : les formats d'échange.
- [7_Docs/performance.md](7_Docs/performance.md) : les chiffres de vitesse et de mémoire, avec leurs
  dates.

## État et feuille de route

- **Un prototype en cours de finition**, pas encore publié. Le modèle commun des crates, la
  documentation de chaque élément public et l'absence de panique depuis l'API publique sont en cours
  de vérification par un test de conformité.
- **La suite** : le rendu (étirement, couleur, sortie à l'écran), une fois la pile finie.
- **Encore provisoires** : les chiffres de vitesse (à remesurer sur la version publiée) et la liste
  exacte des options. Les noms des crates et leur découpage sont stables.

## Licence

starust est sous **licence publique générale GNU, version 3 ou toute version ultérieure**
(GPL-3.0-or-later). Cette seule licence couvre tout le projet, chaque crate comprise.

`starsolve` est un portage en Rust du solveur astrométrique
d'[Asterion v0.5.0](https://github.com/asterion-solver/asterion), et le détecteur d'étoiles de
`startract` est porté du même Asterion v0.5.0. Ce code était à l'origine sous licence Apache 2.0, et
il est intégré à starust sous GPL-3.0-or-later : la licence Apache 2.0 est compatible avec la GPLv3
selon la Free Software Foundation. Comme l'exige la section 4 de la licence Apache 2.0, le code porté
garde ses mentions de copyright et son attribution à Asterion, une copie de la licence Apache 2.0, et
la mention que ses fichiers ont été modifiés, dans un fichier `NOTICE` et un fichier
`LICENSE-Apache-2.0.txt` dans chaque crate concernée.

---

## Why starust?

**starust is a Rust toolkit for astrophotography, from the camera's raw FITS frame to the linear
stack.** It prepares the raw frames (dark, hot pixels, demosaicing), detects and measures the stars,
aligns and stacks live, during the session, and solves the astrometry. Each stage is an independent
library, and five command-line tools drive them.

- **The same result to the bit, wherever we have proven it.** The same computation returns exactly
  the same bits on 1 thread as on N threads, on the portable path as on the vectorized paths (SSE4.1,
  AVX2, NEON), and on the CPU as on the GPU (CUDA, with Metal in progress). Any faster variant that is
  not bit-exact is measured apart, with its gap quantified, and does not go into the tools.
- **Speed, routine by routine.** Each routine aims at its floor: vectorization, paths chosen at run
  time, GPU. For instance, on an Intel i7-7700HQ with 8 threads, the whole stack of 443 raw frames of
  8.3 Mpx, demosaiced with Malvar, runs at 9.4 frames per second (measured 2026-11-29), about 5 times
  the throughput of ALS in Python on the same machine and the same frames (ALS measured 2026-11-24).
  *Provisional figures, to be re-measured on the published version.*
- **Live.** The stack receives the raw frames as the session goes, at a cadence, with a measured
  latency. At 90 % of its maximum throughput it holds without loss or drift, a Raspberry Pi 5
  included (measured 2026-11-24 to 2026-11-26, on an earlier version). *Provisional, to be
  re-measured on the published version.*
- **A measured quality.** We compare the stack, the FWHM and the noise with Siril and with ALS. A
  guard against the fixed points of the sensor keeps a raw frame from being aligned on its hot
  pixels.
- **Independent building blocks.** A library pulls in only what it needs: `starmeter` does not
  depend on `starprep`, and `starstack` works without CUDA.

All the figures, with their dates and conditions: [7_Docs/performance.md](7_Docs/performance.md).

## At a glance

- **Nine libraries** (crates) and **five command-line tools**, in Rust.
- **The rule of the bit**: the same result whatever the number of threads, the vectorized path and
  the processor, CPU or GPU.
- **Proven on real machines**: Intel and AMD x86, Apple M1, Raspberry Pi 5, and NVIDIA cards.
- **License**: GPL-3.0-or-later.

| platform | status |
|---|---|
| Linux x86_64 | proven (i7 Kaby Lake), CUDA included (GTX 1050M) |
| Windows x86_64 (MSVC, gnullvm) | proven (Ryzen Zen+, Ultra 7 Lion Cove), CUDA included (GTX 1070, Blackwell). The windows-gnu target is excluded: it does not hold the bit |
| macOS ARM64 | proven (M1). Metal is a prototype, bit-exact |
| Linux ARM64 (Raspberry Pi 5) | proven. A binary optimized for the Pi is planned |
| Windows ARM64 | planned, experimental and not validated |
| macOS x86 | not supported |

AMD graphics cards are not supported.

## Software

### The crates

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

What each crate exposes: [7_Docs/crates.md](7_Docs/crates.md).

### The command-line tools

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
provisional: [7_Docs/tools.md](7_Docs/tools.md).

### The exchange formats

- **`coadd-stars/1`**: a list of stars per image, in JSON, with its spec and its conformance vectors,
  written by the detection and read by the solver.
- **The hot-pixel map**: a JSON file, written by `starprep` and read by the stack and by `starmeter`.
- **`starmeter/1`**: the measurements of an image.
- **The stack record**: each raw frame, its alignment, its named rejections, the timings per stage.
- **`rusterion-solution/1`** and **`rusterion-bench/1`**: what `starsolve` writes. These names are
  provisional.

Numbers are written as the shortest decimal that reads back to the same binary64. Details:
[7_Docs/formats.md](7_Docs/formats.md).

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

The install commands of the other four tools are not written here yet.

## Documentation

The documentation is in [7_Docs/](7_Docs/):

- [7_Docs/crates.md](7_Docs/crates.md): the nine crates and what they expose.
- [7_Docs/tools.md](7_Docs/tools.md): the five command-line tools and their options.
- [7_Docs/formats.md](7_Docs/formats.md): the exchange formats.
- [7_Docs/performance.md](7_Docs/performance.md): the speed and memory figures, with their dates.

## Status & roadmap

- **A prototype being finished**, not published yet. The common model of the crates, the
  documentation of every public item, and the absence of panics from the public API are being checked
  by a conformance test.
- **Next**: the rendering (stretching, colour, display output), once the stack is finished.
- **Still provisional**: the speed figures (to be re-measured on the published version) and the exact
  list of options. The names of the crates and their split are stable.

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

---

<!-- zurp-readme-footer:begin — paste this block once, at the end of the README, never again: the plate and the signature update themselves at each build of the site — do not edit it -->
<p align="center"><a href="https://zurp-embedded.github.io/"><img src="https://zurp-embedded.github.io/brand/zurp-plate.webp" alt="zUrp Embedded corporate logotype" width="400"></a></p>

<p align="center"><img src="https://zurp-embedded.github.io/brand/signature.png" alt="zUrp Embedded signature" width="400"></p>

<p align="center"><a href="https://zurp-embedded.github.io/">Website</a> · <a href="https://github.com/zUrp-Embedded">GitHub organisation</a></p>
<!-- zurp-readme-footer:end -->
