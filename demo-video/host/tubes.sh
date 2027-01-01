#!/bin/bash
# The seven tubes in two details: 2240, and 1600 for the portable, whose coarse mask gives moiré at 2240.
cd /a/Projects/crt-video/host; set -e; T=../takes; (AS=tubes-most DETAIL=2240 node shots.mjs tubes & AS=tubes-five DETAIL=1600 node shots.mjs tubes & wait) | grep done
ffmpeg -v error -y -i $T/tubes-most.mp4 -i $T/tubes-five.mp4 -filter_complex "[0][1]overlay=enable='between(n,200,249)',format=yuv420p" -r 60 -c:v libx264 -preset veryfast -crf 11 -g 12 -bf 0 -colorspace bt709 -color_primaries bt709 -color_trc bt709 -color_range tv $T/tubes.mp4
cp $T/tubes-most.wav $T/tubes.wav; cp $T/tubes-most.json $T/tubes.json
