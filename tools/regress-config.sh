#!/bin/bash
# Configure (no compile) ekh-bcm2711 in a tree and save the resulting .config.
set -euo pipefail
cd "$1"
./scripts/openmanet_setup.sh -i -b ekh-bcm2711 > "$2.setup.log" 2>&1
cp .config "$2.config"
echo "configured $1 -> $2.config"
