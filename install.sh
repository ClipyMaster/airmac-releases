#!/bin/sh
# AirMac installer.
#   curl -fsSL https://clipymaster.github.io/airmac-releases/install.sh | sh
# Debian/Ubuntu: adds the AirMac apt repository and installs the package (updates come with
# apt upgrade). macOS and other Linux: installs the binary into ~/.local/bin.
set -eu
SITE=https://clipymaster.github.io/airmac-releases
RELEASES=https://github.com/ClipyMaster/airmac-releases/releases/latest/download

os=$(uname -s)
arch=$(uname -m)
say() { printf '%s\n' "$*"; }

if [ "$os" = Linux ] && command -v apt-get >/dev/null 2>&1; then
  SUDO=""
  if [ "$(id -u)" -ne 0 ]; then SUDO=sudo; fi
  say "Adding the AirMac apt repository…"
  $SUDO install -d -m 0755 /etc/apt/keyrings
  curl -fsSL "$SITE/airmac.gpg" | $SUDO tee /etc/apt/keyrings/airmac.gpg >/dev/null
  echo "deb [signed-by=/etc/apt/keyrings/airmac.gpg] $SITE stable main" | $SUDO tee /etc/apt/sources.list.d/airmac.list >/dev/null
  $SUDO apt-get update -o Dir::Etc::sourcelist=sources.list.d/airmac.list -o Dir::Etc::sourceparts=- -o APT::Get::List-Cleanup=0 >/dev/null
  $SUDO apt-get install -y airmac
  bin=airmac
else
  case "$os-$arch" in
    Darwin-arm64) a=darwin-arm64 ;;
    Darwin-x86_64) a=darwin-x64 ;;
    Linux-x86_64) a=linux-x64 ;;
    Linux-aarch64 | Linux-arm64) a=linux-arm64 ;;
    *) say "Sorry, AirMac doesn't support $os $arch yet."; exit 1 ;;
  esac
  dest="$HOME/.local/bin"
  mkdir -p "$dest"
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  say "Downloading AirMac for ${a}…"
  curl -fsSL -o "$tmp/airmac.gz" "$RELEASES/airmac-$a.gz"
  curl -fsSL -o "$tmp/SHA256SUMS" "$RELEASES/SHA256SUMS"
  want=$(grep " airmac-$a.gz\$" "$tmp/SHA256SUMS" | cut -d' ' -f1)
  if command -v sha256sum >/dev/null 2>&1; then got=$(sha256sum "$tmp/airmac.gz" | cut -d' ' -f1); else got=$(shasum -a 256 "$tmp/airmac.gz" | cut -d' ' -f1); fi
  if [ -z "$want" ] || [ "$want" != "$got" ]; then say "Checksum mismatch; not installing."; exit 1; fi
  gunzip -c "$tmp/airmac.gz" > "$tmp/airmac"
  chmod 755 "$tmp/airmac"
  mv "$tmp/airmac" "$dest/airmac"
  bin="$dest/airmac"
  say "Installed $bin"
  case ":$PATH:" in
    *":$dest:"*) bin=airmac ;;
    *) say "(Add $dest to your PATH to run it as just 'airmac'.)" ;;
  esac
fi

say ""
say "Done. Start it with:            $bin"
say "Start it at every login with:   $bin --install-service"
