#!/bin/bash
# The opening in two details: 2240 from afar, where 3840 gives moiré, and 3840 for the phosphor close up. They cross over as the camera moves in.
cd /a/Projects/crt-video/host; set -e; T=../takes; (AS=open-far DETAIL=2240 node shots.mjs open & AS=open-near DETAIL=3840 node shots.mjs open & wait) | grep done; A=326; D=16
ffmpeg -v error -y -i $T/open-far.mp4 -i $T/open-near.mp4 -filter_complex "[0]trim=end_frame=$((A+D)),setpts=PTS-STARTPTS,settb=1/60,fps=60[a];[1]trim=start_frame=$A,setpts=PTS-STARTPTS,settb=1/60,fps=60[b];[a][b]xfade=duration=$(awk "BEGIN{print $D/60}"):offset=$(awk "BEGIN{print $A/60}"),format=yuv420p" -r 60 -c:v libx264 -preset veryfast -crf 11 -g 12 -bf 0 -colorspace bt709 -color_primaries bt709 -color_trc bt709 -color_range tv $T/open.mp4
cp $T/open-far.wav $T/open.wav; cp $T/open-far.json $T/open.json; ffprobe -v error -count_packets -show_entries stream=nb_read_packets -of csv=p=0 $T/open.mp4
