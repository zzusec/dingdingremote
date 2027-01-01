#!/bin/bash
#
# Runs on GitHub, on the branch release-assets of the release repository. Takes the packages that
# `request` lists from the website, checks them and adds them to the draft release.
# The publisher (scripts/sync-github-release.sh) checks the draft again before it goes public.
#
#   request:  v1.2.3                       or "selftest": a draft of its own, deleted afterwards
#             https://website/downloads/…  the directory the packages are in
#             <sha256>  <package>          one line each

set -euo pipefail

die() { echo "::error::$*"; exit 1; }

{ read -r tag; read -r base; } <request
list="$(sed 1,2d request)"
[[ "$tag" =~ ^(v[0-9]+\.[0-9]+\.[0-9]+|selftest)$ ]] || die "bad version"
[[ "$base" =~ ^https://remote\.llkan\.com/downloads(/ddr-release-[0-9a-f]{48})?$ ]] || die "bad address"
[ -n "$list" ] || die "no packages"
while read -r sha name rest; do
    [[ "$sha" =~ ^[0-9a-f]{64}$ && "$name" =~ ^DDRemote-[0-9]+\.[0-9]+\.[0-9]+[a-z0-9.-]+$ && -z "$rest" ]] || die "bad package line"
done <<<"$list"

repo="$GITHUB_REPOSITORY"
if [ "$tag" = selftest ]; then
    tag="selftest-$GITHUB_RUN_ID"
    gh release create "$tag" -R "$repo" --draft --latest=false --title "$tag" --notes ""
    trap 'gh release delete "$tag" -R "$repo" --yes' EXIT
fi
[ "$(gh release view "$tag" -R "$repo" --json isDraft --jq .isDraft)" = true ] || die "$tag is not a draft"

# "uploaded", "starter" (an upload that broke off) with its number, or nothing
state() {
    gh release view "$tag" -R "$repo" --json assets \
        --jq ".assets[] | select(.name == \"$1\") | .state + \" \" + (.apiUrl | split(\"/\") | last)"
}

fetch() {
    local sha="$1" name="$2" try found id
    found="$(state "$name")" || return 1
    case "$found" in uploaded*) echo "$name: already there"; return 0 ;; esac
    for try in 1 2 3 4 5 6; do
        # Another address each time: a cache in between may be stuck on one.
        if curl -fsSL --connect-timeout 20 --speed-limit 100000 --speed-time 20 --max-time 600 \
            -o "$name" "$base/$name?r=$GITHUB_RUN_ID-$try" && echo "$sha  $name" | sha256sum -c --quiet; then
            break
        fi
        [ "$try" -lt 6 ] || return 1
        sleep $((try * 2))
    done
    for try in 1 2 3 4; do
        found="$(state "$name")" || found=unknown
        case "$found" in
            uploaded*) echo "$name: done"; return 0 ;;
            starter*) id="${found#* }"; gh api -X DELETE "repos/$repo/releases/assets/$id" || true ;;
        esac
        gh release upload "$tag" -R "$repo" "$name" || sleep $((try * 3))
    done
    case "$(state "$name")" in uploaded*) echo "$name: done" ;; *) return 1 ;; esac
}

pids=()
while read -r sha name; do
    fetch "$sha" "$name" &
    pids+=($!)
done <<<"$list"
failed=0
for pid in "${pids[@]}"; do wait "$pid" || failed=1; done
[ "$failed" = 0 ] || die "some packages are missing"
if [[ "$tag" == selftest-* ]]; then
    gh release view "$tag" -R "$repo" --json assets --jq '.assets[] | "\(.digest | ltrimstr("sha256:"))  \(.name)"' | sort >got
    sort <<<"$list" | diff - got && echo "selftest passed"
fi
