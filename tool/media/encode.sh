#!/bin/sh
# Encodes the frames from generate_media_test.dart as WebP for the README
# and pub.dev. Needs img2webp and cwebp (brew install webp).
set -e
cd "$(dirname "$0")/../.."
anim() { # name, frames dir
  img2webp -loop 0 -lossy -q 72 -m 6 -d 67 build/media/$2/*.png -o screenshots/$1.webp
}
mkdir -p screenshots
anim hero hero
anim motion_kit motion
anim summary_card summary_anim
cwebp -quiet -q 85 build/media/top_list/0000.png -o screenshots/top_list.webp
ls -lh screenshots
