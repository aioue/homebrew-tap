# homebrew-tap

```sh
brew install aioue/tap/claude-watch
brew install aioue/tap/adb-phone-mic   # then run adb-phone-mic setup, see the caveats
```

To bump a formula, change the tag in its `url` and set `sha256` to the output of `curl -sL <url> | shasum -a 256`.

`adb-phone-mic` is built from source (Xcode Command Line Tools, Apple silicon, macOS 26). Its `sha256` is a placeholder until the `v0.1.0` tag exists. The install needs a second step, `adb-phone-mic setup`, for the audio drivers and LaunchAgents, which live outside Homebrew. adb comes from `brew install --cask android-platform-tools`, which a formula cannot depend on.
