#!/usr/bin/env bash
# RECETTE RUST : les toolchains Rust d'une crate — celle de `rust-toolchain.toml`, qui sert aux
# tests, et la MSRV du `rust-version` de son `Cargo.toml` —, puis les crates de son `Cargo.lock` :
# chacune téléchargée une fois, vérifiée, rangée sous `$LCARS_CI_CACHE_DIR`, relue ensuite. Ni
# rustup, ni le volume `~/.rustup`, ni le volume `~/.cargo/registry`.
#
#   bash scripts/ci/recettes/rust.sh rust <crate>
#                                     les toolchains : une entrée immuable par version et par jeu
#                                     de composants
#   bash scripts/ci/recettes/rust.sh rust-deps <crate>
#                                     les crates de `<crate>/Cargo.lock`, téléchargées une fois,
#                                     rangées de même, lues par cargo comme une source « vendored »
#
# `crate` est le répertoire de la crate, celui qui porte `Cargo.toml`, `Cargo.lock` et `sommes-ci`
# (`.` si elle est à la racine du dépôt). `rust-toolchain.toml` est lu dans ce répertoire ou, à
# défaut, dans le premier de ses parents qui en porte un (là où rustup le trouverait).
#
# LA MÉTHODE. Aucune toolchain n'est lue sur un volume ni installée par rustup : `~/.rustup` est
# partagé par le runner entre tous les projets et entre jobs simultanés, rustup n'y verrouille rien,
# et y lire une toolchain imposait un réglage du runner pour chaque version d'un projet (sa MSRV
# comprise). Trois entrées immuables, rangées comme le dit le socle, par `entree_immuable` :
#
#   rust/<version>-<triple>-<somme, 16>/    une toolchain : chaque composant (`rustc`, `cargo`,
#                                           `rust-std`, puis ceux de `components`), pris en
#                                           archive sur static.rust-lang.org, vérifié contre sa
#                                           somme déclarée AVANT toute extraction, puis installé
#                                           par le `install.sh` de son archive (`--prefix` :
#                                           l'entrée). `rustc` y trouve sa bibliothèque d'après son
#                                           propre chemin : rien à réécrire après la publication.
#                                           La somme du nom est celle de la liste « composant
#                                           somme » : un composant ajouté est une autre entrée.
#   cargo-vendor/<clé>/vendor/              les crates de `Cargo.lock` (`cargo vendor`), et
#   cargo-vendor/<clé>/config.toml          la configuration qui les substitue à crates.io
#
# LES TOOLCHAINS. Celle des tests est le `channel` de `rust-toolchain.toml`, une version datée
# (`<majeur>.<mineur>.<correctif>` ; `stable`, `nightly`, une date : refusés), au profil `minimal`
# (déclaré : tout autre profil est refusé, ses composants se déclarent dans `components`, sur une
# ligne ; une ligne `targets` est refusée : cette recette ne pose que la cible de l'hôte). La MSRV
# est celle du `rust-version` de `<crate>/Cargo.toml`, au profil minimal : `rust-version` donne
# souvent `<majeur>.<mineur>`, qui n'épingle aucune archive. Sa version complète est donc
# celle que le projet déclare dans `sommes-ci` : la seule version déclarée dont le
# `<majeur>.<mineur>` est celui de `rust-version` (ou, si `rust-version` est complet, celle-là
# exactement). Aucune, ou deux, sont refusées, rouge, et le journal dit quoi déclarer. Une MSRV à
# la version des tests est la toolchain des tests. Une crate sans `rust-version` n'a pas de MSRV :
# seule la toolchain des tests est posée.
# LES CRATES. `cargo vendor --locked` les prend sur crates.io dans un `CARGO_HOME` propre à la
# préparation, effacé avant la publication : le volume `~/.cargo/registry` du runner n'est jamais
# écrit (deux jobs de deux conteneurs n'y partagent pas le verrou de cargo, `.package-cache`, qui
# est à la racine de `CARGO_HOME`). `--locked` : les sommes de `Cargo.lock` sont celles que cargo
# vérifie. La préparation prouve, sans réseau, que la crate se résout sur l'entrée
# (`CARGO_NET_OFFLINE=true cargo fetch --locked`). La clé est la somme de la version de `cargo` du
# job et de `Cargo.lock` : changer une dépendance ou de toolchain change l'entrée. L'entrée porte la
# somme de son contenu (`.contenu`), recalculée à chaque lecture : modifiée depuis sa publication,
# elle est refusée, rouge. Cargo ne lit pas une source substituée dans son environnement (essayé
# avec le cargo des tests de ci-banc : `CARGO_SOURCE_CRATES_IO_REPLACE_WITH` est ignoré) : la
# configuration de l'entrée est LIÉE en `${CARGO_HOME:-~/.cargo}/config.toml` — `~/.cargo` n'est pas
# un volume, le lien meurt avec le job —, et un fichier qui y serait déjà, et qui n'est pas un
# lien, n'est pas touché : rouge.
#
# CE QU'UN PROJET RUST COPIE POUR AVOIR LA MÊME CI. Pas d'action de setup, pas de rustup, pas
# d'`actions/cache` :
#   · `scripts/ci/socle.sh` et cette recette, tels quels, au même endroit l'un de l'autre ;
#   · les steps « Outils — Rust » et « Dépendances — Rust » du `ci.yml`, avant son step de test,
#     avec le `if:` de ce step et leur `shell:` de mesure : `bash scripts/ci/recettes/rust.sh rust
#     <crate>` et `… rust-deps <crate>`.
# CE QU'IL DÉCLARE, dans son dépôt :
#   · `rust-toolchain.toml` (dans `<crate>` ou au-dessus) : `channel = "<version>"`, datée,
#     `profile = "minimal"`, et ses composants, s'il en a : `components = ["clippy", …]` ;
#   · `<crate>/Cargo.toml`, avec son `rust-version` s'il a une MSRV, et `<crate>/Cargo.lock` commité ;
#   · `<crate>/sommes-ci`, une ligne par composant de chaque toolchain, pour chaque cible du runner :
#       rust <version> <triple> <composant> <sha256>
#     où `<triple>` est `<arch>-unknown-linux-gnu` (`x86_64`, `aarch64`), `<composant>` le nom de
#     l'archive `<composant>-<version>-<triple>.tar.xz` (`rustc`, `cargo`, `rust-std`, `clippy`…),
#     et la somme le champ `xz_hash` de `[pkg.<composant>.target.<triple>]` dans
#     `https://static.rust-lang.org/dist/channel-rust-<version>.toml` (le paquet s'y nomme parfois
#     `<composant>-preview` : `clippy-preview`, `rustfmt-preview`). La MSRV, au profil minimal :
#     `rustc`, `cargo` et `rust-std`. Un composant sans sa ligne est refusé ; le journal dit laquelle.
# CE QUE LA RECETTE POSE pour les steps suivants : le `bin/` de la toolchain des tests sur le `PATH`
# (`$GITHUB_PATH`) ; `RUST_MSRV_TOOLCHAIN`, la racine de la toolchain MSRV (son `bin/` porte
# `cargo` et `rustc`), par `$GITHUB_ENV` ; le lien `${CARGO_HOME:-~/.cargo}/config.toml` et
# `CARGO_NET_OFFLINE=true` (une crate absente est une erreur, jamais un téléchargement). Rien
# d'autre : ni `RUSTUP_HOME`, ni `RUSTC`, ni `CARGO_HOME`. Elle LIT `LCARS_CI_CACHE_DIR`,
# `GITHUB_REPOSITORY`, `GITHUB_PATH`, `GITHUB_ENV`, `RUNNER_TEMP` et `CARGO_HOME`.
# LES LIGNES DE `## Test` QUI VONT AVEC, dans son step de test : le prérequis de la toolchain des
# tests (le `cargo` et le `rustc` du `PATH` sont à la version de `rust-toolchain.toml`, et ses
# composants sont là, sinon 75), celui de la MSRV (`RUST_MSRV_TOOLCHAIN`, posée par le step, et
# son `rustc` au `rust-version`, sinon 75 : une variable de `$GITHUB_ENV`, absente hors de la CI),
# `cargo fetch` (75 s'il échoue : un pod sans réseau), puis la MSRV, les composants et les tests :
#   command -v cargo >/dev/null && v=$(sed -n 's/^channel *= *"\(.*\)"$/\1/p' rust-toolchain.toml) && [ "$(cargo -V | cut -d' ' -f2)" = "$v" ] && [ "$(rustc -V | cut -d' ' -f2)" = "$v" ] && command -v cargo-clippy >/dev/null || { echo "Prérequis absent : cargo, rustc et clippy (la toolchain de rust-toolchain.toml)."; exit 75; }
#   [ -x "${RUST_MSRV_TOOLCHAIN:-}/bin/cargo" ] && rv=$(sed -n 's/^rust-version *= *"\(.*\)"$/\1/p' <crate>/Cargo.toml) && [ -n "$rv" ] && case "$("$RUST_MSRV_TOOLCHAIN/bin/rustc" -V | cut -d' ' -f2)" in "$rv" | "$rv".*) ;; *) false ;; esac || { echo "Prérequis absent : la MSRV (le rust-version de <crate>/Cargo.toml, par RUST_MSRV_TOOLCHAIN)."; exit 75; }
#   cargo fetch --locked --manifest-path <crate>/Cargo.toml || { echo "Prérequis absent : les crates de <crate>/Cargo.lock."; exit 75; }
#   env PATH="$RUST_MSRV_TOOLCHAIN/bin:$PATH" cargo check --locked --all-targets --manifest-path <crate>/Cargo.toml --target-dir <crate>/target/msrv
#   cargo clippy --locked --all-targets --manifest-path <crate>/Cargo.toml -- -D warnings
#   cargo test --locked --manifest-path <crate>/Cargo.toml
# (`env PATH=…` : le `cargo` et le `rustc` de la MSRV, les deux, avant ceux des tests ; son propre
# répertoire de build, pour ne pas mêler deux versions de `rustc` dans un même `target/`.)
# LE VOLUME QU'ELLE DEMANDE : aucun. `~/.rustup` et `~/.cargo/registry` restent sur le runner pour
# les projets qui n'ont pas adopté cette recette ; elle ne les lit ni ne les écrit.
# LES RUNS QUI LA PROUVENT. Mesuré, le `ci.yml` de ci-banc à `name:` et `on:` près, même tête : à
# froid (run 6523), « Outils — Rust » reçoit 254 682 018 octets et en écrit 2 573 283 328 (dont
# 859 791 360 annulés avant le disque) en 57,5 s — les sept archives font 245 Mo, les deux arbres
# posés 644 466 178 octets (les tests, avec `clippy`) et 518 450 409 (la MSRV), et chaque arbre
# est écrit deux fois, extrait puis copié sous l'entrée par son `install.sh` ; « Dépendances —
# Rust » reçoit 36 003 octets et en écrit 450 560 en 0,5 s (l'entrée : 44 339 octets) ; le job dure
# 178,5 s. À chaud (run 6524), le premier reçoit 0 octet et en écrit 8 192, le second 0 et 4 096,
# et « Suite » reçoit 280 octets : ni toolchain, ni index, ni crate ne sont retéléchargés.
# Non essayé : extraire chaque composant directement sous l'entrée (`tar --strip-components=2`,
# sans `install.sh`) épargnerait la copie : la somme des deux arbres, environ 1,1 Go écrits au froid
# du run 6523, une fois par version.
# DEUX JOBS QUI PRÉPARENT LES MÊMES TOOLCHAINS ET LES MÊMES CRATES (run 6522, les deux partis sans
# entrée Rust, dans une racine propre à l'essai, retirée à la fin) : celle des tests, préparée de
# 12:15:11.62 à 42.26 (b) et de 11.65 à 43.22 (a) ; la MSRV, de 12:15:42.31 à 12:16:18.74 (b) et de
# 12:15:43.30 à 12:16:10.09 (a) ; les crates, de 12:16:18.92 à 19.35 (b) et de 18.98 à 19.35 (a).
# Chaque fois, le perdant du `mv -T` le dit (« un autre job a publié l'entrée entre-temps : la
# sienne est lue, la mienne jetée ») ; deux entrées `rust/`, une `cargo-vendor/`, aucun `.prepa.*`
# restant ; le `cargo` du `PATH`, `RUST_MSRV_TOOLCHAIN` et le lien de la configuration sont les
# entrées publiées ; le volume `~/.cargo/registry` : aucun chemin écrit pendant le job ; les deux
# jobs verts, et les lignes Rust de `## Test` aussi (le `cargo check` de la MSRV joue son `rustc`).
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/../socle.sh"

RUST_DIST="https://static.rust-lang.org/dist"

# Les valeurs que lisent la préparation et la validité d'une toolchain : sa version, la cible de
# l'hôte, et ses composants avec leur somme déclarée (« <composant> <sha256> », une ligne chacun).
TC_VERSION="" TC_TRIPLE="" TC_SOMMES=""

tc_valide() {
  [ -x "$1/bin/cargo" ] && [ -x "$1/bin/rustc" ] && [ "$(cat "$1/.sommes" 2>/dev/null)" = "$TC_SOMMES" ]
}

preparer_tc() {
  local d="$1" a="$1/.archives" comp sha paquet v
  mkdir "$a"
  # Toutes les archives d'abord, chacune vérifiée contre sa somme : rien n'est extrait d'une
  # archive qui ne l'a pas passée (une somme fausse sort ici, et le `trap` efface la préparation).
  while read -r comp sha; do
    telecharger "$RUST_DIST/$comp-$TC_VERSION-$TC_TRIPLE.tar.xz" "$a/$comp.tar.xz" sha256 "$sha"
  done <<<"$TC_SOMMES"
  while read -r comp sha; do
    paquet="$comp-$TC_VERSION-$TC_TRIPLE"
    tar -xJf "$a/$comp.tar.xz" -C "$a" --no-same-owner
    (cd "$a/$paquet" && bash ./install.sh --prefix="$d" --disable-ldconfig >/dev/null)
    rm -rf "${a:?}/$paquet" "$a/$comp.tar.xz"
  done <<<"$TC_SOMMES"
  rmdir "$a"
  for comp in rustc cargo; do
    v=$("$d/bin/$comp" -V | cut -d' ' -f2)
    if [ "$v" != "$TC_VERSION" ]; then
      echo "outils : le $comp posé dit « $v », pas $TC_VERSION : l'entrée n'est pas publiée."
      exit 1
    fi
  done
  printf '%s\n' "$TC_SOMMES" >"$d/.sommes"
}

# `poser_toolchain <sommes-ci> <version> <composant>…` : rend dans ENTREE la toolchain `<version>`
# de l'hôte, avec ces composants, chacun à sa somme déclarée.
poser_toolchain() {
  local decl="$1" v="$2" comp sha manque=""
  shift 2
  TC_VERSION="$v"
  TC_SOMMES=""
  for comp in "$@"; do
    if sha=$(declaration "$decl" rust "$v" "$TC_TRIPLE" "$comp") && [[ "$sha" =~ ^[0-9a-f]{64}$ ]]; then
      TC_SOMMES+="$comp $sha"$'\n'
    else
      manque+="         rust $v $TC_TRIPLE $comp <sha256>"$'\n'
    fi
  done
  if [ -n "$manque" ]; then
    echo "outils : pas de somme déclarée pour Rust $v ($TC_TRIPLE) : ajouter à $decl les lignes"
    printf '%s' "$manque"
    echo "         depuis le xz_hash de chaque composant dans $RUST_DIST/channel-rust-$v.toml"
    exit 1
  fi
  TC_SOMMES=$(printf '%s' "$TC_SOMMES" | LC_ALL=C sort)
  entree_immuable "$(parent_cache rust)" "$v-$TC_TRIPLE-$(printf '%s\n' "$TC_SOMMES" | sha256sum | cut -c1-16)" \
    preparer_tc tc_valide "Rust $v ($(printf '%s' "$TC_SOMMES" | cut -d' ' -f1 | tr '\n' ' ' | sed 's/ $//'))"
}

# Le `rust-toolchain.toml` qui vaut pour `$1` : le sien, ou celui du premier parent qui en porte un.
fichier_toolchain() {
  local d
  d=$(cd "$1" && pwd)
  while :; do
    [ -f "$d/rust-toolchain.toml" ] && { printf '%s' "$d/rust-toolchain.toml"; return 0; }
    [ "$d" = / ] && return 1
    d=$(dirname "$d")
  done
}

cmd_rust() {
  local crate="$1" decl="$1/sommes-ci" tcf chan profil ligne comps c rv versions msrv tests
  [ -f "$crate/Cargo.toml" ] || { echo "outils : pas de $crate/Cargo.toml : rien à poser."; exit 1; }
  tcf=$(fichier_toolchain "$crate") || {
    echo "outils : pas de rust-toolchain.toml dans $crate ni au-dessus : rien à poser."
    exit 1
  }
  chan=$(sed -n 's/^channel *= *"\(.*\)"$/\1/p' "$tcf" | head -n 1)
  if ! [[ "$chan" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "outils : $tcf doit épingler une version datée (lu : '${chan}')."
    exit 1
  fi
  profil=$(sed -n 's/^profile *= *"\(.*\)"$/\1/p' "$tcf" | head -n 1)
  if [ "$profil" != minimal ]; then
    echo "outils : $tcf doit dire profile = \"minimal\" (lu : '${profil}') ; ses autres composants"
    echo "         se déclarent dans components."
    exit 1
  fi
  if grep -q '^targets *=' "$tcf"; then
    echo "outils : $tcf déclare des targets : cette recette ne pose que la cible de l'hôte."
    exit 1
  fi
  comps=""
  ligne=$(grep '^components *=' "$tcf" | head -n 1 || true)
  if [ -n "$ligne" ]; then
    case "$ligne" in
      *\]*) ;;
      *) echo "outils : $tcf : components se déclare sur une ligne, [\"…\", …]."; exit 1 ;;
    esac
    comps=$(printf '%s' "${ligne#*=}" | tr -d '[]",' | xargs)
    for c in $comps; do
      [[ "$c" =~ ^[a-z][a-z0-9-]*$ ]] || { echo "outils : $tcf : composant illisible : '$c'."; exit 1; }
    done
  fi
  case "$(uname -m)" in
    x86_64 | aarch64) TC_TRIPLE="$(uname -m)-unknown-linux-gnu" ;;
    *) echo "outils : architecture $(uname -m) non portée par cette recette."; exit 1 ;;
  esac

  # shellcheck disable=SC2086 # les composants, un mot chacun
  poser_toolchain "$decl" "$chan" rustc cargo rust-std $comps
  tests="$ENTREE"
  publier_path "$tests/bin"
  "$tests/bin/cargo" --version
  echo "outils : Rust $chan (rust-toolchain.toml) : $tests/bin, sur le PATH."

  rv=$(sed -n 's/^rust-version *= *"\(.*\)"$/\1/p' "$crate/Cargo.toml" | head -n 1)
  if [ -z "$rv" ]; then
    if grep -q '^rust-version' "$crate/Cargo.toml"; then
      echo "outils : $crate/Cargo.toml : rust-version illisible (rust-version = \"<majeur>.<mineur>\" attendu)."
      exit 1
    fi
    echo "outils : $crate/Cargo.toml n'a pas de rust-version : pas de MSRV à poser."
    return 0
  fi
  if ! [[ "$rv" =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?$ ]]; then
    echo "outils : $crate/Cargo.toml : rust-version illisible (lu : '${rv}')."
    exit 1
  fi
  versions=$(awk '$1 == "rust" && $2 ~ /^[0-9]+\.[0-9]+\.[0-9]+$/ { print $2 }' "$decl" 2>/dev/null | LC_ALL=C sort -u |
    while read -r c; do
      if [ "$c" = "$rv" ] || [ "${c%.*}" = "$rv" ]; then printf '%s\n' "$c"; fi
    done)
  case "$(printf '%s' "$versions" | grep -c . || true)" in
    1) msrv="$versions" ;;
    0)
      echo "outils : rust-version = \"$rv\" ($crate/Cargo.toml) : aucune toolchain de $decl ne lui"
      echo "         correspond. Y déclarer la MSRV, sa version complète, au profil minimal :"
      echo "         « rust <$rv.x> $TC_TRIPLE <rustc|cargo|rust-std> <sha256> »."
      exit 1
      ;;
    *)
      echo "outils : rust-version = \"$rv\" ($crate/Cargo.toml) : plusieurs toolchains de $decl lui"
      echo "         correspondent ($(printf '%s' "$versions" | tr '\n' ' ')) : n'en garder qu'une."
      exit 1
      ;;
  esac
  if [ "$msrv" = "$chan" ]; then
    publier_env RUST_MSRV_TOOLCHAIN "$tests"
    echo "outils : MSRV $msrv (rust-version $rv) : la toolchain des tests."
    return 0
  fi
  poser_toolchain "$decl" "$msrv" rustc cargo rust-std
  publier_env RUST_MSRV_TOOLCHAIN "$ENTREE"
  "$ENTREE/bin/cargo" --version
  echo "outils : MSRV $msrv (rust-version $rv) : RUST_MSRV_TOOLCHAIN=$ENTREE"
}

# La crate dont l'entrée des crates est préparée.
VENDOR_CRATE=""

vendor_valide() {
  [ -d "$1/vendor" ] && [ -f "$1/config.toml" ] && [ -f "$1/.contenu" ] &&
    [ "$(cat "$1/.contenu")" = "$(somme_contenu "$1")" ]
}

# La configuration de cargo qui substitue les crates de `$1` à crates.io.
config_vendor() {
  printf '[source.crates-io]\nreplace-with = "vendored-sources"\n\n[source.vendored-sources]\ndirectory = "%s"\n' "$1"
}

# Joué avec la toolchain des tests de ce job sur le `PATH`.
preparer_vendor() {
  local d="$1" final="$2"
  (
    # Un `CARGO_HOME` à la préparation : le registre que `cargo vendor` remplit n'est pas celui du
    # job (un volume partagé), et il est effacé avant la publication.
    export CARGO_HOME="$d/.cargo-home"
    unset CARGO_NET_OFFLINE
    cargo vendor --quiet --locked --manifest-path "$VENDOR_CRATE/Cargo.toml" "$d/vendor" >/dev/null
    mkdir -p "$d/vendor"
    # Tout ce que la suite lira est dans l'entrée : sans réseau, la crate se résout sur elle.
    export CARGO_HOME="$d/.verification" CARGO_NET_OFFLINE=true
    mkdir "$CARGO_HOME"
    config_vendor "$d/vendor" >"$CARGO_HOME/config.toml"
    cargo fetch --locked --manifest-path "$VENDOR_CRATE/Cargo.toml"
  )
  rm -rf "${d:?}/.cargo-home" "${d:?}/.verification"
  config_vendor "$final/vendor" >"$d/config.toml"
  somme_contenu "$d" >"$d/.contenu"
}

cmd_rust_deps() {
  local crate="$1" v cle cfg
  VENDOR_CRATE="$crate"
  [ -f "$crate/Cargo.lock" ] || { echo "outils : pas de $crate/Cargo.lock : rien à poser."; exit 1; }
  command -v cargo >/dev/null || { echo "outils : cargo absent du PATH (« rust.sh rust » d'abord)."; exit 1; }
  # La version que le job a vraiment sur son PATH : c'est elle qui prépare et lit les crates.
  v=$(cargo -V)
  cle=$({ printf '%s\n' "$v"; cat "$crate/Cargo.lock"; } | sha256sum | cut -c1-16)

  entree_immuable "$(parent_cache cargo-vendor)" "$cle" preparer_vendor vendor_valide \
    "les crates de $crate/Cargo.lock ($v)"
  cfg="${CARGO_HOME:-$HOME/.cargo}/config.toml"
  mkdir -p "$(dirname "$cfg")"
  lier "$ENTREE/config.toml" "$cfg" || {
    echo "         La configuration de cargo du job est à lui : cette recette ne la remplace pas."
    exit 1
  }
  publier_env CARGO_NET_OFFLINE true
  echo "outils : $cfg → $ENTREE/config.toml, CARGO_NET_OFFLINE=true : la suite lit ses crates sans rien télécharger."
}

usage() {
  echo "usage : $0 rust <crate> | rust-deps <crate>" >&2
  exit 2
}

[ -n "${2:-}" ] || usage
case "${1:-}" in
  rust) cmd_rust "$2" ;;
  rust-deps) cmd_rust_deps "$2" ;;
  *) usage ;;
esac
