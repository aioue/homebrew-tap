class ClaudeWatch < Formula
  desc "Terminal monitor for Claude Code prompt-cache, plan usage and sign-in expiry"
  homepage "https://github.com/aioue/claude-watch"
  url "https://github.com/aioue/claude-watch/archive/refs/tags/v1.1.1.tar.gz"
  # update after tagging: curl -sL <url> | shasum -a 256
  sha256 "61cf3ed1d5b0abb74312eedc8b81865099cd331a3b59e4bb7096d7530123f8de"
  license "MIT"

  # Stdlib-only package: no virtualenv or pip resources needed. The wrapper
  # pins this exact Python so the tool does not depend on whatever python3 is first on PATH.
  depends_on "python@3.14"

  def install
    libexec.install "src/claude_watch"
    python = formula_opt_bin("python@3.14")/"python3.14"
    (bin/"claude-watch").write_env_script python, "-m claude_watch", PYTHONPATH: libexec
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/claude-watch --version")
  end
end
