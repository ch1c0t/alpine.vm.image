#!/bin/sh
set -eu

for script in scripts/ci/*.sh; do
  sh -n "$script"
done

ruby -c scripts/ci/test-guest-agent.rb

for script in scripts/ci/comment-images.js \
  scripts/ci/comment-images/*.js; do
  node --check "$script"
done
