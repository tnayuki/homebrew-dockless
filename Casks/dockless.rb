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
  version "0.6.2"
  sha256 "b93c87e4d77ef1cccc45f5ee6f0ad14ed903f015e08ef7ac661ba0d5250cd95d"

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

  # dockless and the GPU libraries beside it are ad-hoc signed (dockless with the hypervisor
  # entitlement, no Developer ID); strip the quarantine so Gatekeeper does not refuse them. A
  # quarantined library is refused when dockless loads it for --gpus, with a dialog offering to
  # move it to the Trash.
  postflight_steps do
    run "/usr/bin/xattr", args: [
      "-d", "com.apple.quarantine",
      "{{staged_path}}/dockless",
      "{{staged_path}}/libgfxstream_backend.dylib",
      "{{staged_path}}/libvulkan_kosmickrisp.dylib",
    ]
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
