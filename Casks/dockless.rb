# typed: false
# frozen_string_literal: true

# Homebrew Cask for dockless.
#
# Each release is a `vX.Y.Z` tag in the dockless repository, built and published as that tag's
# GitHub Release; this file names the version and the zip's sha256, and the two lines holding them
# are written by that tag's own workflow.
#
#   brew install --cask tnayuki/dockless/dockless
cask "dockless" do
  version "0.1.0"
  sha256 "0000000000000000000000000000000000000000000000000000000000000000"

  url "https://github.com/tnayuki/dockless/releases/download/v#{version}/dkl.zip"
  name "dockless"
  desc "Linux containers, one lightweight VM each, behind the Docker Engine API"
  homepage "https://github.com/tnayuki/dockless"

  livecheck do
    url :url
    strategy :github_latest
  end

  # Hypervisor.framework on Apple Silicon runs arm64 guests only, and dkl is built for macOS 26.
  # dkl is the server; Docker's own CLI and compose are its clients.
  depends_on arch: :arm64
  depends_on formula: %w[docker docker-compose]
  depends_on macos: :tahoe

  binary "dkl"

  # dkl is ad-hoc signed (with the hypervisor entitlement, no Developer ID); strip the quarantine
  # so Gatekeeper does not refuse it.
  postflight_steps do
    run "/usr/bin/xattr", args: ["-d", "com.apple.quarantine", "{{staged_path}}/dkl"]
  end

  # The launch agent is left alone by a plain uninstall: an upgrade is an uninstall and an install,
  # and the agent names Homebrew's bin/dkl, which an upgrade keeps. `dkl service uninstall` takes it
  # away; so does --zap, with the images, containers and volumes.
  zap launchctl: "com.dockless.dkl",
      trash:     [
        "~/.dockless",
        "~/Library/LaunchAgents/com.dockless.dkl.plist",
      ]

  caveats <<~EOS
    To have launchd start the server when a client connects, and Docker's CLI use it:
      dkl service install
      docker context create dockless --docker host=unix://$HOME/.dockless/docker.sock
      docker context use dockless

    For `docker compose`, add to ~/.docker/config.json:
      "cliPluginsExtraDirs": ["#{HOMEBREW_PREFIX}/lib/docker/cli-plugins"]

    Before uninstalling (other than with --zap): dkl service uninstall
  EOS
end
