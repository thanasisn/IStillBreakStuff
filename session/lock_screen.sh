#!/usr/bin/env bash

#### Lock screen with a custom image

BASE_IMG="$HOME/MISC/Media/IMAGES/debian_Vader.png"
TARGET="/dev/shm/CONKY/lockimage.png"
COLOR="black"
MYLOG="$HOME/MISC/Media/LOGO/rout.svg"
LAPLOG="/home/athan/MISC/Media/LOGO/LAP3_t_bg.png"
REACTLOG="/home/athan/MISC/Media/LOGO/react-large.png"
GAP=20

mkdir -p "/dev/shm/CONKY"

## get image target resolution
resol="$(xrandr | grep -o " connected .*" | grep -o "[0-9]\+x[0-9]\+" | sort -n | tail -n 1)"
echo "$resol"

# Base composite (nixos.svg background + Vader center, extended to screen)
magick \
  -background     "$COLOR"                            \
  -density 200    "$HOME/MISC/Media/IMAGES/nixos.svg" \
  -gravity center "$BASE_IMG"                         \
  -composite                                          \
  -extent         "$resol"                            \
  "$TARGET"

# Logo size: 10% box, square
LOGO_W=$(( ${resol%x*} / 15 ))
LOGO_H=$(( ${resol#*x} / 15 ))
SIDE=$(( LOGO_W < LOGO_H ? LOGO_W : LOGO_H ))

# --- Masked REACTLOG (leftmost) ---
magick \
  \( "$REACTLOG" -background none \
     -filter Catrom \
     -resize "${SIDE}x${SIDE}" \
     -gravity center -extent "${SIDE}x${SIDE}" \
     -unsharp 0x0.75+0.75+0.008 \) \
  \( -size "${SIDE}x${SIDE}" xc:none \
     -fill white -draw "circle $((SIDE/2)),$((SIDE/2)) $((SIDE/2)),0" \) \
  -alpha off -compose CopyOpacity -composite \
  "/dev/shm/CONKY/react_masked.png"

# --- Masked LAPLOG (middle) ---
magick \
  \( "$LAPLOG" -background none -density 300 \
     -filter Catrom \
     -resize "${SIDE}x${SIDE}" \
     -gravity center -extent "${SIDE}x${SIDE}" \
     -unsharp 0x0.75+0.75+0.008 \) \
  \( -size "${SIDE}x${SIDE}" xc:none \
     -fill white -draw "circle $((SIDE/2)),$((SIDE/2)) $((SIDE/2)),0" \) \
  -alpha off -compose CopyOpacity -composite \
  "/dev/shm/CONKY/lap_masked.png"

# --- Masked MYLOG (rightmost) ---
magick \
  \( "$MYLOG" -background none -density 300 \
     -filter Catrom \
     -resize "${SIDE}x${SIDE}" \
     -gravity center -extent "${SIDE}x${SIDE}" \
     -unsharp 0x0.75+0.75+0.008 \) \
  \( -size "${SIDE}x${SIDE}" xc:none \
     -fill white -draw "circle $((SIDE/2)),$((SIDE/2)) $((SIDE/2)),0" \) \
  -alpha off -compose CopyOpacity -composite \
  "/dev/shm/CONKY/mylog_masked.png"

# --- Combine side-by-side: REACT | GAP | LAP | GAP | MYLOG ---
STRIP_W=$(( SIDE * 3 + GAP * 2 ))
magick \
  -size "${STRIP_W}x${SIDE}" xc:none \
  "/dev/shm/CONKY/react_masked.png" -geometry "+0+0"                 -composite \
  "/dev/shm/CONKY/lap_masked.png"   -geometry "+$((SIDE+GAP))+0"     -composite \
  "/dev/shm/CONKY/mylog_masked.png" -geometry "+$((2*(SIDE+GAP)))+0" -composite \
  "/dev/shm/CONKY/logos_strip.png"

# --- Overlay strip bottom-right ---
magick "$TARGET" "/dev/shm/CONKY/logos_strip.png" \
  -gravity southeast -geometry +20+20 \
  -composite "$TARGET"

echo "$TARGET"

## lock screen with tiled image
nohup i3lock -t -c 000000 -i "$TARGET"
sleep 15

## blank screen
xset dpms force off
