#!/usr/bin/env bash
# Writes the Homebrew cask for a release and pushes it to mahiruslu/homebrew-tap.
#
#   scripts/update-homebrew-tap.sh VERSION SHA256
#   scripts/update-homebrew-tap.sh VERSION SHA256 --print   # just print the cask
#
# Env: TAP_DEPLOY_KEY  private SSH deploy key with write access to the tap repository.
#                      Without it the push is skipped.
set -euo pipefail

version="${1:?version}"
sha="${2:?sha256}"
mode="${3:-}"

cask() {
  cat <<CASK
cask "speakeasy" do
  version "$version"
  sha256 "$sha"

  url "https://github.com/mahiruslu/speakeasy/releases/download/v#{version}/Speakeasy.zip"
  name "Speakeasy"
  desc "Menu-bar dictation that runs entirely on your Mac"
  homepage "https://github.com/mahiruslu/speakeasy"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on arch: :arm64
  depends_on macos: :sonoma

  app "Speakeasy.app"

  uninstall quit: "io.github.mahiruslu.speakeasy"

  zap trash: [
    "~/Library/Application Support/Dictation",
    "~/Library/Caches/io.github.mahiruslu.speakeasy",
    "~/Library/Preferences/io.github.mahiruslu.speakeasy.plist",
  ]
end
CASK
}

if [ "$mode" = "--print" ]; then
  cask
  exit 0
fi

if [ -z "${TAP_DEPLOY_KEY:-}" ]; then
  echo "::warning::HOMEBREW_TAP_DEPLOY_KEY is not set; the Homebrew tap was not updated."
  exit 0
fi

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
printf '%s\n' "$TAP_DEPLOY_KEY" > "$work/key"
chmod 600 "$work/key"
export GIT_SSH_COMMAND="ssh -i $work/key -o IdentitiesOnly=yes -o StrictHostKeyChecking=accept-new"

git clone --depth 1 git@github.com:mahiruslu/homebrew-tap.git "$work/tap"
mkdir -p "$work/tap/Casks"
cask > "$work/tap/Casks/speakeasy.rb"
cd "$work/tap"
git add Casks/speakeasy.rb
if git diff --cached --quiet; then
  echo "Cask already at $version."
  exit 0
fi
git -c user.name="github-actions[bot]" -c user.email="41898282+github-actions[bot]@users.noreply.github.com" \
  commit -m "speakeasy $version"
git push origin HEAD
echo "Homebrew tap updated to $version."
