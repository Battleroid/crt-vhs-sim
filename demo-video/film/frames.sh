#!/bin/bash
# frames.sh out cropWxH+X+Y take:frame ... : full-size crops of frames, two to a row
cd /a/Projects/crt-video; o=$1; c=$2; shift 2; i=0; ps=""; rm -rf look/tmp-$o; mkdir -p look/tmp-$o
for a in "$@"; do t=${a%:*}; n=${a#*:}; ffmpeg -v error -y -ss $(awk "BEGIN{print ($n>30?$n-30:0)/60}") -i takes/$t.mp4 -vf "select=eq(n\,$((n>30?30:n))),crop=$c" -frames:v 1 look/tmp-$o/$(printf %02d $i).png & i=$((i+1)); done; wait
ffmpeg -v error -y -i look/tmp-$o/%02d.png -vf "tile=2x$(((i+1)/2))" -frames:v 1 look/$o.png
