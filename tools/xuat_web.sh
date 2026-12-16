#!/usr/bin/env bash
# Xuất bản web rồi đẩy lên nhánh gh-pages (GitHub Pages: https://teggi2028.github.io/car-match-vng/).
# Chạy từ thư mục gốc project: bash tools/xuat_web.sh
set -euo pipefail
mkdir -p build/web
godot --headless --path . --export-release "Web" build/web/index.html
tmp=$(mktemp -d)
cp build/web/* "$tmp"/ && touch "$tmp/.nojekyll"
rev=$(git rev-parse --short HEAD)
git -C "$tmp" init -q -b gh-pages
git -C "$tmp" add -A
git -C "$tmp" -c user.name="$(git config user.name)" -c user.email="$(git config user.email)" commit -qm "Bản web xuất từ main $rev"
git -C "$tmp" push -qf "$(git remote get-url origin)" gh-pages
rm -rf "$tmp"
echo "Đã đưa bản web $rev lên gh-pages"
