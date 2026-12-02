#!/usr/bin/env sh
# Memasang skill engineering-guardrails ke Claude Code dan/atau Codex.
#
#   ./install.sh                  pasang ke Claude Code dan Codex
#   ./install.sh codex            hanya Codex (atau: claude)
#   ./install.sh all --always-on  sekaligus tambahkan aturan ke CLAUDE.md / AGENTS.md
#   ./install.sh all --uninstall  hapus skill (aturan always-on dihapus manual)
#
# HOME_DIR=/path ./install.sh     ganti folder home (untuk pengujian)
set -eu

TARGET="${1:-all}"
MODE="${2:-}"
HOME_DIR="${HOME_DIR:-$HOME}"
SKILL="engineering-guardrails"
HERE="$(cd "$(dirname "$0")" && pwd)"
SOURCE="$HERE/skills/$SKILL"
SNIPPET="$HERE/snippets/always-on.md"
MARKER="## Engineering guardrails"

case "$TARGET" in
  all|claude|codex) ;;
  *) echo "Target tidak dikenal: $TARGET (pakai: all | claude | codex)" >&2; exit 1 ;;
esac

install_for() {
  name="$1"; root="$2"; rules="$3"
  dest="$root/skills/$SKILL"

  if [ "$MODE" = "--uninstall" ]; then
    if [ -d "$dest" ]; then rm -rf "$dest"; echo "[$name] skill dihapus: $dest"
    else echo "[$name] skill tidak terpasang."; fi
    return
  fi

  rm -rf "$dest"
  mkdir -p "$root/skills"
  cp -R "$SOURCE" "$dest"
  echo "[$name] skill terpasang: $dest"

  if [ "$MODE" = "--always-on" ]; then
    file="$root/$rules"
    if [ -f "$file" ] && grep -qF "$MARKER" "$file"; then
      echo "[$name] aturan always-on sudah ada di $file"
    else
      if [ -s "$file" ]; then printf '\n\n' >> "$file"; fi
      cat "$SNIPPET" >> "$file"
      echo "[$name] aturan always-on ditambahkan ke $file"
    fi
  fi
}

if [ "$TARGET" = "all" ] || [ "$TARGET" = "claude" ]; then
  install_for "Claude Code" "$HOME_DIR/.claude" "CLAUDE.md"
fi
if [ "$TARGET" = "all" ] || [ "$TARGET" = "codex" ]; then
  install_for "Codex" "$HOME_DIR/.codex" "AGENTS.md"
fi

if [ "$MODE" != "--uninstall" ]; then
  echo
  echo "Selesai. Mulai sesi baru di agent supaya skill terbaca."
fi
