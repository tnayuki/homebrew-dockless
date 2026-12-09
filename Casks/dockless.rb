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
  version "0.2.1"
  sha256 "a6e4210e884beb7d805a7b1bbb19c706fcf6643c5bfba1d1257addbab7373a6c"

  url "https://github.com/tnayuki/dockless/releases/download/v#{version}/dockless.zip"
  name "dockless"
  desc "Linux containers, one lightweight VM each, behind the Docker Engine API"
  homepage "https://github.com/tnayuki/dockless"

  livecheck do
    url :url
    strategy :github_latest
  end

  # Hypervisor.framework on Apple Silicon runs arm64 guests only, and dockless is built for macOS 26.
  # dockless is the server; Docker's own CLI and compose are its clients.
  depends_on arch: :arm64
  depends_on formula: %w[docker docker-compose]
  depends_on macos: :tahoe

  binary "dockless"

  # dockless is ad-hoc signed (with the hypervisor entitlement, no Developer ID); strip the quarantine
  # so Gatekeeper does not refuse it.
  postflight_steps do
    run "/usr/bin/xattr", args: ["-d", "com.apple.quarantine", "{{staged_path}}/dockless"]
  end

  # The launch agent is left alone by a plain uninstall: an upgrade is an uninstall and an install,
  # and the agent names Homebrew's bin/dockless, which an upgrade keeps. `dockless service uninstall` takes it
  # away; so does --zap, with the images, containers and volumes.
  zap launchctl: "dev.tnayuki.dockless",
      trash:     [
        "~/.dockless",
        "~/Library/LaunchAgents/dev.tnayuki.dockless.plist",
      ]

  caveats <<~EOS
    To have launchd start the server when a client connects, and Docker's CLI use it:
      dockless service install
      docker context create dockless --docker host=unix://$HOME/.dockless/docker.sock
      docker context use dockless

    For `docker compose`, add to ~/.docker/config.json:
      "cliPluginsExtraDirs": ["#{HOMEBREW_PREFIX}/lib/docker/cli-plugins"]

    Before uninstalling (other than with --zap): dockless service uninstall
  EOS
end
