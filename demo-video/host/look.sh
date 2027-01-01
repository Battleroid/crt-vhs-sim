#!/bin/bash
# look.sh stride shots...: a few frames of each shot, as one picture
. /home/claude/video/env.sh; export STRIDE=$1 OUT=/home/claude/video/fast/; shift; for s in "$@"; do timeout 280 node ${SCRIPT:-shots.mjs} $s > ../fast/$s.log 2>&1; rg -v "^Warn|ms a frame" ../fast/$s.log | tail -5; n=$(ffprobe -v error -count_packets -show_entries stream=nb_read_packets -of csv=p=0 ../fast/$s.mp4); ffmpeg -v error -y -i ../fast/$s.mp4 -vf "scale=640:-1,tile=4x$(( (n+3)/4 ))" -frames:v 1 ../shots/$s.png; done
