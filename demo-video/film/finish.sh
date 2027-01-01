#!/bin/bash
# From the recordings to the finished film: finish.sh [folder with the recordings]
set -e; V=/home/claude/video; B=/home/claude/battleroid/bloodshot; unset VK_LAYER_PATH VK_INSTANCE_LAYERS; export BLOOD_CC=clang-19 WGPU_HOME=/home/claude/tools/wgpu
cd $V/film; node edit.mjs $1; cp crt_sim_demo.blood $B/src/examples/flagship/; cd $B; ./scripts/bloodshot build crt_sim_demo | tail -1
./scripts/bloodshot render crt_sim_demo $V/build/film.mp4 2>&1 | tail -1
# Down to -21 LUFS, with the picture as it is
I=$(ffmpeg -hide_banner -i $V/build/film.mp4 -af ebur128 -f null - 2>&1 | rg "I: " | tail -1 | rg -o -- "-[0-9.]+"); G=$(python3 -c "print(round(-21 - ($I), 2))")
ffmpeg -v error -y -i $V/build/film.mp4 -c:v copy -af "volume=${G}dB" -c:a aac -b:a 192k -movflags +faststart $V/build/crt-sim-demo.mp4; echo "was $I LUFS, moved by $G dB"; ls -la $V/build/crt-sim-demo.mp4
