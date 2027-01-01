#!/bin/bash
# Records crt-look's own screen: tui.sh [program]. A real terminal on a screen of its own, real keys.
B=${1:-/home/claude/video/main/build/crt-look}; O=/home/claude/video/tuirec; export DISPLAY=:77 LIBGL_ALWAYS_SOFTWARE=1; mkdir -p $O; rm -f /videos/*-crt.mp4
cat > $O/alacritty.toml <<'T'
[window]
dimensions = { columns = 90, lines = 24 }
padding = { x = 30, y = 24 }
dynamic_padding = true
decorations = "None"
[font]
size = 25.0
normal = { family = "JetBrains Mono" }
[colors.primary]
background = "#0f1217"
foreground = "#e6e9ee"
[colors.cursor]
cursor = "#e6e9ee"
[cursor.style]
blinking = "Off"
T
Xvfb :77 -screen 0 1920x1080x24 > $O/x.log 2>&1 & X=$!
sleep 1; cd /videos; PS1='$ ' alacritty --config-file $O/alacritty.toml --working-directory /videos -e bash --norc --noprofile > $O/a.log 2>&1 & A=$!
for i in $(seq 40); do W=$(xdotool search --class alacritty 2>/dev/null | tail -1); [ -n "$W" ] && break; sleep .25; done; xdotool windowmove $W 0 0 windowsize $W 1920 1080 windowfocus $W; sleep 1
xdotool type --window 0 "PS1='$ '; export PATH=$(dirname $B):\$PATH; clear"; xdotool key Return; sleep .7
ffmpeg -v error -y -f x11grab -draw_mouse 0 -framerate 60 -video_size 1920x1080 -i :77 -c:v libx264 -preset ultrafast -qp 4 $O/raw.mp4 < /dev/null & F=$!; sleep .8; T0=$(date +%s%N); : > $O/keys.txt
k() { echo "$(( ($(date +%s%N) - T0) / 1000000 )) $1" >> $O/keys.txt; xdotool key $1; sleep $2; }
for c in c r t minus l o o k; do k $c .035; done; sleep .1; k Return .45          # the program, on its own
k Return .3; for i in $(seq ${DOWNS:-4}); do k Down .07; done; sleep .12; k Return .6   # the look
k Return .3; k Down .2; k Return .35; k Home .12; k Return .8                    # the video
k Return 18                                                                     # render
kill -INT $F; wait $F 2>/dev/null; kill $A; sleep .3; kill $X; wait 2>/dev/null; cat $O/keys.txt | tr '\n' ';'; ls -la /videos $O
