#!/usr/bin/env bash
#
# install-parsers.sh — download, compile and install tree-sitter parsers
# (plus their highlight queries) for Neovim's *native* treesitter support.
#
# No nvim-treesitter or luarocks needed — just git + a C compiler.
#
# Usage:
#   ./scripts/install-parsers.sh              # install everything in the list
#   ./scripts/install-parsers.sh templ go     # install only the named languages
#
# Installs to:
#   $XDG_DATA_HOME/nvim/site/parser/<lang>.so
#   $XDG_DATA_HOME/nvim/site/queries/<lang>/*.scm
#
# Restart Neovim afterwards — running instances keep old parsers loaded.

set -euo pipefail

XDG_DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
PARSER_DEST="$XDG_DATA/nvim/site/parser"
QUERY_DEST="$XDG_DATA/nvim/site/queries"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

CC="${CC:-cc}"
CXX="${CXX:-c++}"

command -v git >/dev/null || { echo "error: git not found" >&2; exit 1; }
command -v "$CC" >/dev/null 2>&1 || { echo "error: C compiler '$CC' not found" >&2; exit 1; }

# lang|repo-url|src-dir|queries-dir
#   src-dir:     dir inside the repo containing parser.c (default: src)
#                typescript and tsx live in one repo, in separate dirs
#   queries-dir: dir inside the repo with the .scm files.
#                If empty, resolution order is:
#                  queries/<lang>, <src-dir>/queries, queries
#
# To add a parser: find its grammar repo, check where parser.c and the
# .scm files live, add one line here.
PARSERS=(
  "templ|https://github.com/vrischmann/tree-sitter-templ|src|queries/templ"
  "go|https://github.com/tree-sitter/tree-sitter-go|src|queries"
  "astro|https://github.com/virchau13/tree-sitter-astro|src|queries"
  "bash|https://github.com/tree-sitter/tree-sitter-bash|src|queries"
  "css|https://github.com/tree-sitter/tree-sitter-css|src|queries"
  "html|https://github.com/tree-sitter/tree-sitter-html|src|queries"
  "javascript|https://github.com/tree-sitter/tree-sitter-javascript|src|queries"
  "json|https://github.com/tree-sitter/tree-sitter-json|src|queries"
  "solidity|https://github.com/JoranHonig/tree-sitter-solidity|src|queries"
  "toml|https://github.com/tree-sitter/tree-sitter-toml|src|queries"
  "typescript|https://github.com/tree-sitter/tree-sitter-typescript|typescript/src|queries"
  "tsx|https://github.com/tree-sitter/tree-sitter-typescript|tsx/src|queries"
  "yaml|https://github.com/tree-sitter-grammars/tree-sitter-yaml|src|queries"
  "zig|https://github.com/tree-sitter-grammars/tree-sitter-zig|src|queries"
)

is_wanted() {
  # no args = want everything
  [ ${#wanted[@]} -eq 0 ] && return 0
  local w
  for w in "${wanted[@]}"; do [ "$w" = "$1" ] && return 0; done
  return 1
}

install_one() {
  local lang="$1" url="$2" srcdir="${3:-src}" qdir="${4:-}"
  local clone="$WORK/$lang"

  echo "==> $lang"
  git clone -q --depth 1 "$url" "$clone"

  # -- compile ---------------------------------------------------------
  # scanner.cc must be linked with a C++ compiler (it pulls in the C++
  # runtime); parser.c compiles fine with either.
  local compiler="$CC"
  local sources=("$clone/$srcdir/parser.c")
  if [ -f "$clone/$srcdir/scanner.cc" ]; then
    compiler="$CXX"
    sources+=("$clone/$srcdir/scanner.cc")
  elif [ -f "$clone/$srcdir/scanner.c" ]; then
    sources+=("$clone/$srcdir/scanner.c")
  fi

  "$compiler" -O2 -fPIC -shared -I "$clone/$srcdir" \
    -o "$WORK/$lang.so" "${sources[@]}"

  # -- resolve queries --------------------------------------------------
  if [ -z "$qdir" ]; then
    if [ -d "$clone/queries/$lang" ]; then qdir="queries/$lang"
    elif [ -d "$clone/$srcdir/queries" ]; then qdir="$srcdir/queries"
    elif [ -d "$clone/queries" ]; then qdir="queries"
    fi
  fi

  # -- install -----------------------------------------------------------
  mkdir -p "$PARSER_DEST" "$QUERY_DEST/$lang"
  mv "$WORK/$lang.so" "$PARSER_DEST/$lang.so"
  echo "    parser  -> $PARSER_DEST/$lang.so"

  if [ -n "$qdir" ] && [ -d "$clone/$qdir" ]; then
    rm -rf "$QUERY_DEST/$lang"
    cp -r "$clone/$qdir" "$QUERY_DEST/$lang"
    echo "    queries -> $QUERY_DEST/$lang"
  else
    echo "    no queries found for '$lang' — highlighting may fall back"
    echo "    to the built-in syntax files"
  fi
}

wanted=("$@")
for entry in "${PARSERS[@]}"; do
  IFS='|' read -r lang url srcdir qdir <<< "$entry"
  is_wanted "$lang" || continue
  install_one "$lang" "$url" "$srcdir" "$qdir"
done

echo
echo "done — restart neovim to pick up the new parsers."

