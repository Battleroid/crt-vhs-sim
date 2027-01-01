#!/bin/bash
# sheet.sh take every cols: a contact sheet of a take, one frame in `every`
cd /a/Projects/crt-video; ffmpeg -v error -y -i takes/$1.mp4 -vf "select='not(mod(n,$2))',scale=640:-2,drawtext=fontfile=build/Barlow-SemiBold.ttf:text='%{n}':x=8:y=8:fontsize=26:fontcolor=white:box=1:boxcolor=black,tile=${3:-3}x${4:-4}" -frames:v 1 -fps_mode passthrough look/$1.jpg
