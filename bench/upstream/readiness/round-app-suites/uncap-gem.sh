#!/bin/bash
# uncap-gem.sh NAME VERSION [DEP]: the released gem with its required_ruby_version upper bound dropped (or, with DEP,
# its version limits on that dependency) and nothing else changed, as a one-commit git repository in /tmp/readiness-gems/NAME (Bundler builds a git gem's extension, not a path
# gem's). The manifest bumps the gem to that repository on both trees.
set -euo pipefail
name=$1 version=$2 dep=${3:-} dest=/tmp/readiness-gems/$1
[ -d "$dest" ] && exit 0
edit='s/^(\s*s\.required_ruby_version = ).*/\1Gem::Requirement.new(">= 3.0")/'
[ -z "$dep" ] || edit="s/^(\\s*s\\.add_(runtime_)?dependency\\(%q<$dep>\\.freeze, ).*/\\1[\">= 1.0\".freeze])/"
gem() { mise exec "ruby@$ECO_RUBY" -- gem "$@"; }
tmp=$(mktemp -d); mkdir -p /tmp/readiness-gems
(cd "$tmp" && gem fetch "$name" -v "$version" --platform ruby >/dev/null && gem unpack "$name-$version.gem" >/dev/null &&
  gem spec "$name-$version.gem" --ruby | sed -E "$edit" > "$name-$version/$name.gemspec")
rm -rf "$dest"; mv "$tmp/$name-$version" "$dest"; rm -rf "$tmp"
export GIT_AUTHOR_DATE=2000-01-01T00:00:00Z GIT_COMMITTER_DATE=2000-01-01T00:00:00Z
/usr/bin/git -C "$dest" init -q -b main
/usr/bin/git -C "$dest" -c core.excludesFile=/dev/null add -Af
/usr/bin/git -C "$dest" -c user.name=readiness -c user.email=readiness@invalid -c commit.gpgsign=false -c core.hooksPath=/dev/null commit -qm "$name $version"
