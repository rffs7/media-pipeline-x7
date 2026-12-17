#!/usr/bin/env bash
set -euo pipefail
PROJ="${1:?pasta do projeto}"; DUR="${2:?duracao}"; BLOCO="${3:-35}"; WORKERS="${4:-2}"
mkdir -p saida/blocos
ini=0; n=1
while awk "BEGIN{exit !($ini < $DUR)}"; do
  fim=$(awk "BEGIN{f=$ini+$BLOCO; if(f>$DUR) f=$DUR; print f}")
  out="saida/blocos/parte${n}.mp4"
  if [ -f "$out" ] && ffprobe -v error -show_entries format=duration -of csv=p=0 "$out" >/dev/null 2>&1; then
    echo "[bloco $n] ja existe, pulando"
  else
    echo "[bloco $n] $ini-$fim"
    (cd "$PROJ/hyperframes" && "$GITHUB_WORKSPACE/node_modules/.bin/hyperframes" render --quality delivery --workers "$WORKERS" --start "$ini" --end "$fim" --output "$GITHUB_WORKSPACE/$out")
  fi
  ini=$fim; n=$((n+1))
done
# concatena blocos na ordem
inputs=(); filtro=""
i=0
for f in $(ls saida/blocos/parte*.mp4 | sort -V); do
  inputs+=(-i "$f"); filtro="${filtro}[$i:v][$i:a]"; i=$((i+1))
done
ffmpeg -y -v error "${inputs[@]}" -filter_complex "${filtro}concat=n=${i}:v=1:a=1[v][a]" -map "[v]" -map "[a]" -c:v libx264 -crf 16 -preset medium -c:a aac -b:a 192k saida/final.mp4
ffprobe -v error -show_entries format=duration,size -of default=nw=1 saida/final.mp4
