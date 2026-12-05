#!/usr/bin/env bash
# adapt_repo.sh
# Adapte les projets Quartus et les scripts Questa a l'arborescence du depot :
#   rtl/  tb/  sim/  quartus/  programs/  docs/
#
#  - quartus/*.qsf : VHDL_FILE -> ../rtl/<f>.vhd, EDA_TEST_BENCH_FILE -> ../tb/<f>.vht
#                    + ajoute les fichiers de rtl/ qui ne sont pas encore listes
#  - sim/*.do      : chemins des vcom/vlog -> $REPO/rtl/... et $REPO/tb/...
#                    ($REPO est deduit de l'emplacement du script .do)
#  - .gitignore    : fichiers generes (db, simulation, .bak, ...)
#
# Usage : ./adapt_repo.sh [-n|--dry-run] [--no-add] [REPO]
#   -n         affiche les modifications sans rien ecrire
#   --no-add   ne rajoute pas les fichiers rtl/ manquants dans les .qsf
#   REPO       racine du depot (defaut : dossier courant)
# Les fichiers modifies sont sauvegardes en <fichier>.orig (une seule fois).

set -euo pipefail
shopt -s nullglob

DRY=0
ADD=1
REPO=.
while [[ $# -gt 0 ]]; do
  case $1 in
    -n|--dry-run) DRY=1 ;;
    --no-add)     ADD=0 ;;
    -h|--help)    sed -n '2,18p' "$0"; exit 0 ;;
    *)            REPO=$1 ;;
  esac
  shift
done

REPO=$(cd "$REPO" && pwd)
for d in rtl tb sim quartus; do
  [[ -d $REPO/$d ]] || { echo "Dossier manquant : $REPO/$d" >&2; exit 1; }
done

(( DRY )) && echo ">>> MODE SIMULATION : rien n'est ecrit"
echo "Depot : $REPO"
echo

# apply <fichier> <fichier temporaire> : compare, sauvegarde en .orig, ecrit
apply() {
  local f=$1 tmp=$2 rel=${1#"$REPO"/}
  if cmp -s "$f" "$tmp"; then
    echo "  [inchange] $rel"
  else
    echo "  [modifie]  $rel"
    if (( DRY )); then
      diff "$f" "$tmp" | sed 's/^/      /' || true
    else
      [[ -e $f.orig ]] || cp -p "$f" "$f.orig"
      cat "$tmp" > "$f"
    fi
  fi
  rm -f "$tmp"
}

fix_qsf() {
  local q=$1 tmp f n top
  tmp=$(mktemp)
  sed -E \
    -e 's#(-name VHDL_FILE )([^ ]*/)?([^/ ]+\.vhd)#\1../rtl/\3#' \
    -e 's#(-name EDA_TEST_BENCH_FILE )([^ ]*/)?([^/ ]+\.vht)#\1../tb/\3#' \
    "$q" > "$tmp"

  if (( ADD )); then
    for f in "$REPO"/rtl/*.vhd; do
      n=$(basename "$f")
      if ! grep -qF -- "-name VHDL_FILE ../rtl/$n" "$tmp"; then
        echo "set_global_assignment -name VHDL_FILE ../rtl/$n" >> "$tmp"
        echo "      + ajout de rtl/$n"
      fi
    done
  fi

  top=$(sed -nE 's/^set_global_assignment -name TOP_LEVEL_ENTITY +"?([^" ]+)"?.*/\1/p' "$tmp" | head -n1)
  apply "$q" "$tmp"
  echo "      top-level : ${top:-<non defini>}"
  if [[ -n $top ]] && ! grep -qiE "^[[:space:]]*entity[[:space:]]+$top[[:space:]]+is" "$REPO"/rtl/*.vhd 2>/dev/null; then
    echo "      !! aucune entite '$top' dans rtl/ : verifie TOP_LEVEL_ENTITY"
  fi
}

fix_do() {
  local d=$1 tmp A
  tmp=$(mktemp)
  A='/^[[:space:]]*(vcom|vlog)[[:space:]]/'

  if ! grep -q '^set REPO ' "$d"; then
    {
      echo '# racine du depot, deduite de l emplacement de ce script'
      echo 'set REPO [file normalize [file join [file dirname [file normalize [info script]]] ..]]'
      echo
      cat "$d"
    } > "$tmp"
  else
    cat "$d" > "$tmp"
  fi

  sed -E -i \
    -e "${A}s#\{([^}]*/)?([^/}]+\.vhd)\}#\"\$REPO/rtl/\2\"#g" \
    -e "${A}s#\{([^}]*/)?([^/}]+\.vht)\}#\"\$REPO/tb/\2\"#g" \
    -e "${A}s#(^|[[:space:]])([^[:space:]{}\"]*/)?([^[:space:]/{}\"]+\.vhd)([[:space:]]|\$)#\1\"\$REPO/rtl/\3\"\4#g" \
    -e "${A}s#(^|[[:space:]])([^[:space:]{}\"]*/)?([^[:space:]/{}\"]+\.vht)([[:space:]]|\$)#\1\"\$REPO/tb/\3\"\4#g" \
    -e "s#^([[:space:]]*do[[:space:]]+)\{?([^[:space:]{}\"]*/)?wave\.do\}?#\1\"\$REPO/sim/wave.do\"#" \
    "$tmp"

  apply "$d" "$tmp"
}

echo "== Projets Quartus =="
for q in "$REPO"/quartus/*.qsf; do fix_qsf "$q"; done

echo
echo "== Scripts de simulation =="
for d in "$REPO"/sim/*.do; do
  [[ $(basename "$d") == wave.do ]] && continue
  fix_do "$d"
done

echo
echo "== .gitignore =="
gi="$REPO/.gitignore"
for p in 'quartus/db/' 'quartus/incremental_db/' 'quartus/output_files/' \
         'quartus/simulation/' '*.qws' '*.bak*' '*.orig' '*.wlf' 'wlft*' \
         'transcript' 'vsim_stacktrace.vstf'; do
  if ! grep -qxF -- "$p" "$gi" 2>/dev/null; then
    echo "  + $p"
    (( DRY )) || echo "$p" >> "$gi"
  fi
done

if (( ! DRY )) && [[ -d $REPO/.git ]]; then
  echo
  git -C "$REPO" status --short
fi
