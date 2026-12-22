#!/bin/sh
set -eu

image=alpine:3.25
workspace=${GITHUB_WORKSPACE:-$(pwd)}
keys=/etc/apk/keys

sudo docker pull "$image"
sudo install -d -m 0755 "$keys"
sudo docker run --rm \
  --volume "$keys:/host-keys" \
  "$image" \
  sh -ec 'cp -a /etc/apk/keys/. /host-keys/'

sudo tee /usr/local/bin/apk >/dev/null <<EOF
#!/bin/sh
exec docker run --rm \
  --volume "$workspace:$workspace" \
  --workdir "$workspace" \
  "$image" apk "\$@"
EOF

sudo chmod 0755 /usr/local/bin/apk
sudo apk --version
