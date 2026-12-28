#!/bin/sh
# One-time: put your GitHub name into the website and installer.   sh set-github-name.sh yourname
[ -n "${1:-}" ] || { echo "Usage: sh set-github-name.sh YOUR-GITHUB-NAME"; exit 1; }
cd "$(dirname "$0")" || exit 1
sed -i "s/YOURNAME/$1/g" docs/*.html docs/install.sh README.md && echo "Done: the site and installer now point at github.com/$1/spud"
