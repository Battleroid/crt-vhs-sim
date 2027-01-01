#!/bin/bash
# From the recordings to the finished film, on Windows in Git Bash: finish.sh [folder with the recordings]
set -eo pipefail; V=A:/Projects/crt-video; B=/a/Projects/bloodshot
cd /a/Projects/crt-video/film; node edit.mjs $1; cp crt_sim_demo.blood $B/src/examples/flagship/; cd $B; ./scripts/bloodshot build crt_sim_demo 2>&1 | tail -3
./scripts/bloodshot render crt_sim_demo $V/build/film.mp4 2>&1 | tail -2
# Down to -21 LUFS, with the picture as it is
I=$(ffmpeg -hide_banner -i $V/build/film.mp4 -af ebur128 -f null - 2>&1 | rg "I: " | tail -1 | rg -o -e "-[0-9.]+"); G=$(python -c "print(round(-21 - ($I), 2))")
ffmpeg -v error -y -i $V/build/film.mp4 -c:v copy -af "volume=${G}dB" -c:a aac -b:a 192k -movflags +faststart $V/build/crt-sim-demo.mp4; echo "was $I LUFS, moved by $G dB"; ls -la $V/build/crt-sim-demo.mp4
