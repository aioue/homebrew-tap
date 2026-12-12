class AdbPhoneMic < Formula
  desc "Android phone as a Mac microphone over adb, one audio device per phone"
  homepage "https://aioue.net/adb-phone-mic/"
  url "https://github.com/aioue/adb-phone-mic/archive/refs/tags/v0.1.1.tar.gz"
  # update after tagging: curl -sL <url> | shasum -a 256
  sha256 "848d3e5bb767df3a3b0574de88bf728dc97f72d93c37b69a8826052f0894639b"
  # MIT is the app. driver/build-driver.sh is GPL-3.0-only (it patches BlackHole's GPL source, and the
  # built PhoneMic<N>.driver bundles are modified copies of it). RNNoise (BSD-3-Clause) is linked
  # into the app, which ships its notice. all_of because a user gets all three.
  license all_of: ["MIT", "GPL-3.0-only", "BSD-3-Clause"]

  depends_on arch: :arm64
  # swiftc targets the macOS it runs on, and 26 is the only version tested (Info.plist says so too).
  depends_on macos: :tahoe
  depends_on "scrcpy"

  # xiph RNNoise release tarball, not a git checkout: it carries the generated sources and the model
  # data. The Makefile checks the same sha256. :nounzip because the Makefile extracts it itself.
  resource "rnnoise" do
    url "https://github.com/xiph/rnnoise/releases/download/v0.2/rnnoise-0.2.tar.gz", using: :nounzip
    sha256 "90fce4b00b9ff24c08dbfe31b82ffd43bae383d85c5535676d28b0a2b11c0d37"
  end

  # BlackHole at the commit driver/build-driver.sh is tested against (BLACKHOLE_REV in the Makefile,
  # which refuses any other commit). A main-branch commit after v0.7.2, not a tag: the tags lack a
  # NULL check, and a driver built from them fails to load. Keep the two in step.
  resource "blackhole" do
    url "https://github.com/ExistentialAudio/BlackHole.git",
        using:    :git,
        revision: "6008d295ff00c8b57412a23564619963f4ecbeac"
  end

  def install
    blackhole = buildpath/"blackhole-src"
    resource("blackhole").stage blackhole
    # The build uses the Command Line Tools' swiftc, cc and clang directly, and the two resources
    # above, so it needs no network.
    # DYLIB_ID: the scrcpy helper library inside the app already carries the id Homebrew would
    # rewrite it to (its opt path). Homebrew's rewrite fails on it and would also break the app's
    # code signature.
    rnnoise = resource("rnnoise").cached_download
    # VERSION: the release tarball has no git history for the Makefile to read the tag from.
    system "make", "VERSION=#{version}",
                   "RNNOISE_TARBALL=#{rnnoise}",
                   "BLACKHOLE_SRC=#{blackhole}",
                   "DYLIB_ID=#{opt_prefix}/Phone Mic.app/Contents/Resources/scrcpy-recorder-priority.dylib"

    # The app stays in the keg: the LaunchAgent runs it from the stable opt path (see the wrapper
    # below), so an upgrade replaces the running app without copying it anywhere.
    prefix.install "build/Phone Mic.app"
    (pkgshare/"drivers").install Dir["build/drivers/PhoneMic*.driver"]
    (libexec/"scripts").install "scripts/adb-phone-mic", "scripts/install-drivers.sh"
    (libexec/"packaging").install Dir["packaging/*.plist.in"]

    # The opt paths, not the versioned keg, so the LaunchAgent and a re-run after an upgrade find the
    # current version.
    (bin/"adb-phone-mic").write <<~SH
      #!/bin/sh
      # The subcommand comes first (setup, uninstall, help); the keg's paths follow it.
      cmd=${1:-help}
      [ $# -eq 0 ] || shift
      exec "#{opt_libexec}/scripts/adb-phone-mic" "$cmd" --app "#{opt_prefix}/Phone Mic.app" --drivers "#{opt_pkgshare}/drivers" "$@"
    SH
    chmod 0555, bin/"adb-phone-mic"
  end

  def caveats
    <<~EOS
      Run this once to finish the install:
        adb-phone-mic setup
      It asks for your password to install the audio drivers (they live in
      /Library/Audio/Plug-Ins/HAL, outside Homebrew), restarts coreaudiod, so audio drops for a
      moment, and starts the LaunchAgents. Run it again after every `brew upgrade adb-phone-mic`.
      Before `brew uninstall adb-phone-mic`, run:
        adb-phone-mic uninstall

      adb comes from a cask, which a formula cannot depend on:
        brew install --cask android-platform-tools

      The app is signed ad hoc, so after an upgrade macOS asks for its permissions again.
    EOS
  end

  test do
    app = prefix/"Phone Mic.app"
    assert_match "Mach-O 64-bit executable arm64", shell_output("file '#{app}/Contents/MacOS/phone-mic'")
    system "plutil", "-lint", app/"Contents/Info.plist"
    # Only the help text: the setup itself needs sudo and changes the system.
    assert_match "Usage: adb-phone-mic", shell_output("#{bin}/adb-phone-mic help")
  end
end
