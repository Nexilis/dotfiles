#!/usr/bin/env bash
# herdr-core (hc): the helper runner Claude Code uses inside Herdr.app. Pinned,
# because the installer otherwise takes the newest release and the dependency
# cooldown wants one at least 7 days old; hc updates itself later with
# `hc update`. The installer checks the checksum and the Apple signature.
set -uo pipefail

HC_VERSION=0.1.20

if [ -x "$HOME/.local/bin/herdr-core" ]; then
  echo "herdr-core already installed"
  exit 0
fi

curl -fsSL https://releases.herdr.dev/core/install.sh | HC_VERSION=$HC_VERSION sh
