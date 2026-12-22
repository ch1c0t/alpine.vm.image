#!/bin/sh
set -eu

for script in scripts/ci/*.sh; do
  sh -n "$script"
done

for script in scripts/ci/*.rb; do
  ruby -c "$script"
done

for script in scripts/ci/comment-images.js \
  scripts/ci/comment-images/*.js; do
  node --check "$script"
done
