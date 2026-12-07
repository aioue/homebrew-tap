class ClaudeWatch < Formula
  desc "Terminal monitor for Claude Code prompt-cache, plan usage and sign-in expiry"
  homepage "https://github.com/aioue/claude-watch"
  url "https://github.com/aioue/claude-watch/archive/refs/tags/v1.1.2.tar.gz"
  # update after tagging: curl -sL <url> | shasum -a 256
  sha256 "c70993591fb78259da3f7550d5266ed3df56bc00ebec438c95a6b28c96800d89"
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
