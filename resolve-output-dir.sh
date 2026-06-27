#!/usr/bin/env bash
# Resolve the final Distill output directory inside an Obsidian vault.
# Usage:
#   resolve-output-dir.sh [explicit-output-dir]
# Prints the resolved output directory on stdout.
set -euo pipefail

DEFAULT_SUBDIR="${DISTILL_DEFAULT_SUBDIR:-20-knowledge/distill}"

find_vault_for_existing_path() {
  local path="$1"
  local dir
  dir="$(cd "$path" 2>/dev/null && pwd -P)" || return 1

  while [ "$dir" != "/" ]; do
    if [ -d "$dir/.obsidian" ]; then
      printf '%s\n' "$dir"
      return 0
    fi
    dir="$(dirname "$dir")"
  done
  return 1
}

nearest_existing_ancestor() {
  local path="$1"
  while [ ! -e "$path" ]; do
    local parent
    parent="$(dirname "$path")"
    if [ "$parent" = "$path" ]; then
      return 1
    fi
    path="$parent"
  done
  printf '%s\n' "$path"
}

resolve_candidate_dir() {
  local candidate="$1"
  local ancestor vault
  ancestor="$(nearest_existing_ancestor "$candidate")" || return 1
  vault="$(find_vault_for_existing_path "$ancestor")" || return 1

  mkdir -p "$candidate"
  # Keep shellcheck quiet about vault being intentionally used as validation.
  [ -n "$vault" ]
  (cd "$candidate" && pwd -P)
}

if [ -n "${1:-}" ]; then
  resolve_candidate_dir "$1" || {
    echo "输出目录不在 Obsidian vault 内: $1" >&2
    exit 2
  }
  exit 0
fi

if [ -n "${DISTILL_OUTPUT_DIR:-}" ]; then
  resolve_candidate_dir "$DISTILL_OUTPUT_DIR" || {
    echo "DISTILL_OUTPUT_DIR 不在 Obsidian vault 内: $DISTILL_OUTPUT_DIR" >&2
    exit 2
  }
  exit 0
fi

vaults=()
for base in "$HOME/Desktop" "$HOME/Documents" "$HOME/Library/Mobile Documents" "$HOME/Library/CloudStorage"; do
  [ -d "$base" ] || continue
  while IFS= read -r obsidian_dir; do
    vaults+=("$(dirname "$obsidian_dir")")
  done < <(find "$base" -maxdepth 6 -type d -name .obsidian 2>/dev/null)
done

if [ "${#vaults[@]}" -eq 0 ]; then
  echo "未找到 Obsidian vault；请指定 vault 内输出目录或设置 DISTILL_OUTPUT_DIR。" >&2
  exit 3
fi

unique_vaults=()
while IFS= read -r vault; do
  unique_vaults+=("$vault")
done < <(printf '%s\n' "${vaults[@]}" | sort -u)

if [ "${#unique_vaults[@]}" -gt 1 ]; then
  echo "找到多个 Obsidian vault；请指定输出目录:" >&2
  for vault in "${unique_vaults[@]}"; do
    printf '  %s/%s\n' "$vault" "$DEFAULT_SUBDIR" >&2
  done
  exit 4
fi

resolve_candidate_dir "${unique_vaults[0]}/$DEFAULT_SUBDIR"
