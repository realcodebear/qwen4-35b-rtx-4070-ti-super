#!/bin/zsh
# resume-safe download of one Unsloth Qwen 4 file: dl.sh <quant> <part 00001|00002> <dest dir>
q=$1; p=$2; d=$3; f=Qwen4-35B-A3B-$q-$p-of-00002.gguf; mkdir -p "$d"
u=https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF/resolve/main/$q/$f
want=$(curl -sIL "$u" | grep -i x-linked-size | tail -1 | tr -dc 0-9)
while :; do
  have=$(stat -f %z "$d/$f" 2>/dev/null || echo 0); [ "$have" = "$want" ] && break
  curl -sfL -C - --speed-limit 50000 --speed-time 60 -o "$d/$f" "$u"; sleep 3
done
echo "DONE $f $want"
