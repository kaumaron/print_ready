#!/usr/bin/env zsh
# print-border.sh — prep JPGs for print with a white border.
#
# For each JPG it:
#   1. detects orientation (portrait / landscape) from pixel dimensions
#   2. detects the print size (4x6, 5x7, 8x10) from the aspect ratio
#   3. resizes the photo to fit inside the paper minus the border, at 300 DPI
#   4. centers it on white paper of the exact print size
#
# Borders: 0.25" for 4x6 and 5x7, 0.5" for 8x10.
#
# Usage:
#   ./print-border.sh [--crop] [--dpi N] <input folder or files...> [-o output_folder]
#
#   default  Fit mode: nothing is cropped. The border is AT LEAST the target
#            width; on one axis it is slightly wider (e.g. 4x6 → 0.25" sides,
#            0.375" top/bottom) because the photo's ratio is the paper's ratio,
#            not the ratio of the area inside the border.
#   --crop   Fill mode: borders are exactly 0.25"/0.5" on all sides; a thin
#            sliver is trimmed from the photo's long edges (center crop).
#            Photos already cropped to the inside-the-border ratio (see
#            README) are not trimmed at all, in either mode.
#
# Output goes to <output>/4x6, <output>/5x7, <output>/8x10 (default output: ./print-ready).

set -euo pipefail
zmodload zsh/mathfunc

DPI=300
MODE=fit
OUT=./print-ready
TOL=0.03   # max relative difference between photo ratio and print ratio
inputs=()

while (( $# )); do
  case $1 in
    --crop) MODE=crop ;;
    --dpi)  DPI=$2; shift ;;
    -o)     OUT=$2; shift ;;
    -h|--help) sed -n '2,24p' "$0"; exit 0 ;;
    *)      inputs+=("$1") ;;
  esac
  shift
done
(( ${#inputs} )) || { echo "Usage: $0 [--crop] [--dpi N] <folder|files...> [-o output]"; exit 1; }

# Collect JPGs (folders are scanned non-recursively)
files=()
for i in "${inputs[@]}"; do
  if [[ -d $i ]]; then
    files+=("$i"/*.(jpg|jpeg|JPG|JPEG)(N))
  else
    files+=("$i")
  fi
done
(( ${#files} )) || { echo "No JPG files found."; exit 1; }

# size name, short side (in), long side (in), border (in)
sizes=("4x6 4 6 0.25" "5x7 5 7 0.25" "8x10 8 10 0.5")

ok=0; skipped=0
for f in "${files[@]}"; do
  read w h < <(magick "${f}[0]" -auto-orient -format '%w %h\n' info:)
  if (( w > h )); then orient=landscape; long=$w; short=$h
  else                 orient=portrait;  long=$h; short=$w; fi
  ratio=$(( long * 1.0 / short ))

  # Pick the closest print size. A photo can match either the paper ratio
  # (e.g. 4x6 = 1.5) or the inside-the-border ratio (e.g. 3.5x5.5 = 1.571);
  # the latter is what a Capture One "bordered" crop preset produces.
  best=""; bestdiff=99
  for s in "${sizes[@]}"; do
    read name ps pl pb <<< "$s"
    for target in $(( pl * 1.0 / ps )) $(( (pl - 2*pb) / (ps - 2*pb) )); do
      diff=$(( abs(ratio / target - 1) ))
      if (( diff < bestdiff )); then bestdiff=$diff; best=$s; fi
    done
  done
  if (( bestdiff > TOL )); then
    printf '⚠️  SKIP %s — ratio %.3f (%dx%d) matches no print size\n' "${f:t}" $ratio $w $h
    (( skipped++ )) || true; continue
  fi
  read name ps pl pb <<< "$best"

  # Paper and inner (image) area in pixels, oriented to match the photo
  paperS=$(( ps * DPI )); paperL=$(( pl * DPI ))
  b=$(( int(rint(pb * DPI)) ))
  innerS=$(( paperS - 2*b )); innerL=$(( paperL - 2*b ))
  if [[ $orient == landscape ]]; then
    PW=$paperL; PH=$paperS; IW=$innerL; IH=$innerS
  else
    PW=$paperS; PH=$paperL; IW=$innerS; IH=$innerL
  fi

  mkdir -p "$OUT/$name"
  dest="$OUT/$name/${f:t:r}_${name}.jpg"

  if [[ $MODE == crop ]]; then
    resize=(-resize "${IW}x${IH}^" -gravity center -extent "${IW}x${IH}")
  else
    resize=(-resize "${IW}x${IH}")
  fi

  # ICC profile and EXIF are kept; only orientation-agnostic pixels are used
  magick "${f}[0]" -auto-orient -filter Lanczos "${resize[@]}" \
    -background white -gravity center -extent "${PW}x${PH}" \
    -units PixelsPerInch -density $DPI -quality 95 -sampling-factor 4:4:4 \
    "$dest"

  printf '✅ %-30s %-9s %-5s → %s (%dx%d px)\n' "${f:t}" $orient $name "$dest" $PW $PH
  (( ok++ )) || true
done

echo "\nDone: $ok processed, $skipped skipped. Mode: $MODE, ${DPI} DPI."
