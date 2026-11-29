#!/usr/bin/env bash
# Pasang Tim 10 Agen (Opus) dari repo turbojet ke ~/.claude.
# - salin agents/tim-*.md ke ~/.claude/agents (cadangan berkas lama: <nama>.sebelum_turbojet_<tgl>)
# - ~/.claude/skills/tim-10-agen -> folder ini (symlink di Linux, junction di Windows);
#   folder lama dipindah ke ~/.claude/cadangan/
# Agen runner (pelaksana*, pemeriksa) dan skill runner tidak disentuh.
set -euo pipefail
SINI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CL="${CLAUDE_HOME:-$HOME/.claude}"
TGL="$(date +%Y%m%d)"
mkdir -p "$CL/agents" "$CL/skills" "$CL/cadangan"

for f in "$SINI"/agents/tim-*.md; do  # 10 peran Opus
  n="$(basename "$f")"
  if [ -f "$CL/agents/$n" ] && ! cmp -s "$f" "$CL/agents/$n"; then
    cp "$CL/agents/$n" "$CL/cadangan/$n.sebelum_turbojet_$TGL"
  fi
  cp "$f" "$CL/agents/$n"
done
# penelusur (runner Haiku, hanya membaca): model mengikuti agen pelaksana di mesin ini (Pi: claude-haiku-5-5-fb)
M="claude-haiku-5-5"
[ -f "$CL/agents/pelaksana.md" ] && M="$(sed -n 's/^model: *//p' "$CL/agents/pelaksana.md" | head -1)"
if [ -f "$CL/agents/penelusur.md" ]; then cp "$CL/agents/penelusur.md" "$CL/cadangan/penelusur.md.sebelum_$TGL"; fi
sed "s/^model: .*/model: $M/" "$SINI/agents/penelusur.md" > "$CL/agents/penelusur.md"
echo "agen: $(ls "$SINI"/agents/tim-*.md | wc -l) tim + penelusur (model $M) disalin ke $CL/agents"

T="$CL/skills/tim-10-agen"
sudah=0
if [ -L "$T" ] && [ "$(cd "$T" && pwd -P)" = "$(cd "$SINI" && pwd -P)" ]; then sudah=1; fi
if [ "$sudah" = 0 ] && [ -e "$T" ]; then
  case "$(uname -s)" in
    MINGW*|MSYS*|CYGWIN*)
      if cmd //c "dir /AL \"$(cygpath -w "$CL/skills")\"" 2>/dev/null | grep -q "tim-10-agen \["; then sudah=1; fi ;;
  esac
fi
if [ "$sudah" = 1 ]; then
  echo "skill: $T sudah menunjuk ke repo"
else
  [ -e "$T" ] && mv "$T" "$CL/cadangan/tim-10-agen.sebelum_turbojet_$TGL" && echo "skill lama -> $CL/cadangan/"
  case "$(uname -s)" in
    MINGW*|MSYS*|CYGWIN*) MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*' cmd /c mklink /J "$(cygpath -w "$T")" "$(cygpath -w "$SINI")" >/dev/null ;;
    *) ln -s "$SINI" "$T" ;;
  esac
  echo "skill: $T -> $SINI"
fi
for a in pelaksana pelaksana-be pelaksana-fe pelaksana-tes pemeriksa; do
  [ -f "$CL/agents/$a.md" ] || echo "PERINGATAN: agen runner $a belum ada di $CL/agents"
done
[ -f "$CL/skills/runner/SKILL.md" ] || echo "PERINGATAN: skill runner belum ada di $CL/skills/runner"
echo "selesai. Agen baru terbaca di sesi Claude berikutnya."
