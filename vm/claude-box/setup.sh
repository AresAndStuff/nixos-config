#!/bin/sh
# Run once inside the Alpine VM, as root:   sh setup.sh <your-user>
# Installs Nix from Alpine's community repo (multi-user, with the daemon)
# so that `nix-shell` works for that user.
set -eu
user=${1:?usage: sh setup.sh <user>}

# Nix is in the community repo; switch it on if setup-alpine left it off
sed -i -E 's|^#[[:space:]]*(.*/community)$|\1|' /etc/apk/repositories
apk update
apk add nix nix-openrc bash git curl

# Alpine's Nix package expects every Nix user in the "nix" group
addgroup "$user" nix

# nix-command + flakes, for `nix run`, `nix develop` and friends
mkdir -p /etc/nix
grep -q '^experimental-features' /etc/nix/nix.conf 2>/dev/null ||
  echo 'experimental-features = nix-command flakes' >>/etc/nix/nix.conf

rc-update add nix-daemon default
rc-service nix-daemon restart

echo
echo "Done. Log out and back in as $user (for the nix group), then:"
echo "  cd ~/claude-box && nix-shell"
