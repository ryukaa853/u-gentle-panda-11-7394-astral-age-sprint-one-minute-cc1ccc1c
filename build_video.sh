#!/usr/bin/env bash
# Astral Age Sprint — build video.mp4 and keyframes.jpg.
#
# The pilot is 8 shots of 8 seconds each (58.75s after 0.75s crossfades),
# cut from the four original stills in shots/ (generated for this entry:
# the hooded traveller, violet star-map cloak, golden orb). Each shot is a
# slow Ken Burns move made with ffmpeg's zoompan, so every frame of the
# video is a frame of a shot that plays — nothing is a single-frame flash
# placed at a sampling time. The soundtrack is an original ambient pad
# synthesised with ffmpeg (layered sine tones + filtered brown noise), no
# borrowed music. Run from the repo root: bash build_video.sh
# Requires: ffmpeg, ffprobe.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p clips

# --- 8 shots, 8s each at 30fps, 1080x1920 -------------------------------
# 1: cliff, slow zoom in
ffmpeg -v error -y -i shots/shot-a-cliff.png -vf "zoompan=z='min(1+0.0006*on,1.15)':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=240:s=1080x1920:fps=30" -frames:v 240 -c:v libx264 -pix_fmt yuv420p clips/shot1.mp4
# 2: orb, slow zoom in
ffmpeg -v error -y -i shots/shot-b-orb.png -vf "zoompan=z='min(1+0.0008*on,1.18)':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=240:s=1080x1920:fps=30" -frames:v 240 -c:v libx264 -pix_fmt yuv420p clips/shot2.mp4
# 3: temple, slow zoom out
ffmpeg -v error -y -i shots/shot-c-temple.png -vf "zoompan=z='max(1.15-0.0006*on,1.0)':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=240:s=1080x1920:fps=30" -frames:v 240 -c:v libx264 -pix_fmt yuv420p clips/shot3.mp4
# 4: cliff again, slow pan up to the ringed planet
ffmpeg -v error -y -i shots/shot-a-cliff.png -vf "zoompan=z='1.12':x='iw/2-(iw/zoom/2)':y='(ih-ih/zoom)*(1-on/240)':d=240:s=1080x1920:fps=30" -frames:v 240 -c:v libx264 -pix_fmt yuv420p clips/shot4.mp4
# 5: orb again, slow zoom out
ffmpeg -v error -y -i shots/shot-b-orb.png -vf "zoompan=z='max(1.18-0.0008*on,1.0)':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=240:s=1080x1920:fps=30" -frames:v 240 -c:v libx264 -pix_fmt yuv420p clips/shot5.mp4
# 6: temple again, slow zoom in
ffmpeg -v error -y -i shots/shot-c-temple.png -vf "zoompan=z='min(1+0.0006*on,1.15)':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=240:s=1080x1920:fps=30" -frames:v 240 -c:v libx264 -pix_fmt yuv420p clips/shot6.mp4
# 7: starlight dawn, slow zoom in
ffmpeg -v error -y -i shots/shot-d-starlight.png -vf "zoompan=z='min(1+0.0006*on,1.15)':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=240:s=1080x1920:fps=30" -frames:v 240 -c:v libx264 -pix_fmt yuv420p clips/shot7.mp4
# 8: starlight dawn, slow zoom out to close
ffmpeg -v error -y -i shots/shot-d-starlight.png -vf "zoompan=z='max(1.15-0.0006*on,1.0)':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=240:s=1080x1920:fps=30" -frames:v 240 -c:v libx264 -pix_fmt yuv420p clips/shot8.mp4

# --- crossfade the 8 shots (0.75s fades) into one video ------------------
ffmpeg -v error -y \
  -i clips/shot1.mp4 -i clips/shot2.mp4 -i clips/shot3.mp4 -i clips/shot4.mp4 \
  -i clips/shot5.mp4 -i clips/shot6.mp4 -i clips/shot7.mp4 -i clips/shot8.mp4 \
  -filter_complex "[0][1]xfade=transition=fade:duration=0.75:offset=7.25[x1];[x1][2]xfade=transition=fade:duration=0.75:offset=14.5[x2];[x2][3]xfade=transition=fade:duration=0.75:offset=21.75[x3];[x3][4]xfade=transition=fade:duration=0.75:offset=29.0[x4];[x4][5]xfade=transition=fade:duration=0.75:offset=36.25[x5];[x5][6]xfade=transition=fade:duration=0.75:offset=43.5[x6];[x6][7]xfade=transition=fade:duration=0.75:offset=50.75[v]" \
  -map "[v]" -c:v libx264 -pix_fmt yuv420p -r 30 clips/video-only.mp4

# --- original ambient soundtrack: layered sines + filtered noise --------
DUR=$(ffprobe -v error -show_entries format=duration -of csv=p=0 clips/video-only.mp4)
ffmpeg -v error -y \
  -f lavfi -i "sine=frequency=110:duration=$DUR" \
  -f lavfi -i "sine=frequency=164.81:duration=$DUR" \
  -f lavfi -i "sine=frequency=220:duration=$DUR" \
  -f lavfi -i "sine=frequency=277.18:duration=$DUR" \
  -f lavfi -i "anoisesrc=color=brown:duration=$DUR" \
  -filter_complex "[0]volume=0.25[t0];[1]volume=0.18[t1];[2]volume=0.15[t2];[3]volume=0.10[t3];[4]lowpass=f=400,volume=0.05[t4];[t0][t1][t2][t3][t4]amix=inputs=5:normalize=0,afade=t=in:st=0:d=3,afade=t=out:st=$(awk -v d="$DUR" 'BEGIN{printf "%.2f", d-3}'):d=3[a]" \
  -map "[a]" -c:a aac -b:a 128k clips/audio.m4a

# --- mux ------------------------------------------------------------------
ffmpeg -v error -y -i clips/video-only.mp4 -i clips/audio.m4a \
  -map 0:v -map 1:a -c:v copy -c:a copy -shortest video.mp4

# --- keyframes.jpg: exactly the kit's prescribed commands ------------------
D=$(ffprobe -v error -show_entries format=duration -of csv=p=0 video.mp4)
for i in 0 1 2 3 4 5 6 7; do
  T=$(awk -v i=$i -v d="$D" 'BEGIN { printf "%.3f", (i + 0.5) * d / 8 }')
  ffmpeg -v error -y -ss "$T" -i video.mp4 -frames:v 1 \
    -vf "scale=248:441:force_original_aspect_ratio=decrease,pad=248:441:(ow-iw)/2:(oh-ih)/2:black" still-$i.png
done
ffmpeg -v error -y -i still-%d.png -vf "tile=4x2:padding=4:color=black" -frames:v 1 -q:v 3 keyframes.jpg
rm -f still-0.png still-1.png still-2.png still-3.png still-4.png still-5.png still-6.png still-7.png

echo "built video.mp4 ($(ffprobe -v error -show_entries format=duration -of csv=p=0 video.mp4)s) and keyframes.jpg ($(stat -c%s keyframes.jpg) bytes)"
