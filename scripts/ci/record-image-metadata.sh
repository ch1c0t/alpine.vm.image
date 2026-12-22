#!/bin/sh
set -eu

if [ "$#" -ne 5 ]; then
  echo "Usage: record-image-metadata.sh IMAGE SCENARIO FORMAT LAYOUT OUTPUT" >&2
  exit 2
fi

image=$1
scenario=$2
format=$3
layout=$4
output=$5

if [ ! -f "$image" ]; then
  echo "Image does not exist: $image" >&2
  exit 1
fi

mkdir -p "$(dirname "$output")"
size_bytes=$(stat -c '%s' "$image")
sha256=$(sha256sum "$image" | cut -d ' ' -f 1)

jq -n \
  --arg scenario "$scenario" \
  --arg image "$image" \
  --arg format "$format" \
  --arg layout "$layout" \
  --argjson size_bytes "$size_bytes" \
  --arg sha256 "$sha256" \
  '{scenario: $scenario, image: $image,
    format: $format, layout: $layout,
    size_bytes: $size_bytes, sha256: $sha256}' \
  > "$output"
