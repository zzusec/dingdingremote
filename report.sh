#!/bin/bash
# Shows the results on the run page and commits them to the win7-results branch.
set -u
mkdir -p results
cp -r shared/. results/ 2>/dev/null
rm -f results/readme.txt
version="$(cat version)"
verdict=failed
if [ -f shared/done.txt ] && ! grep -q '^FAIL' shared/result.txt; then verdict=passed; fi
{
    echo "# v$version on Windows 7 SP1: $verdict"
    echo
    echo '```'
    tr -d '\r\357\273\277' <shared/result.txt 2>/dev/null || tail -n 30 results/machine.log
    echo '```'
    for picture in results/*.jpg results/*.png; do
        [ -f "$picture" ] && printf '\n![%s](%s)\n' "$(basename "$picture")" "$(basename "$picture")"
    done
    echo
    echo "$GITHUB_SERVER_URL/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID"
} >results/README.md
printf '%s %s %s\n' "$version" "$GITHUB_SHA" "$verdict" >results/verdict
sed -n '1,/^!\[/p' results/README.md | grep -v '^!\[' >>"$GITHUB_STEP_SUMMARY"

work="$(mktemp -d)"
remote="https://x-access-token:$GH_TOKEN@github.com/$GITHUB_REPOSITORY.git"
git clone -q --depth 1 -b win7-results "$remote" "$work" 2>/dev/null || { git init -q -b win7-results "$work"; git -C "$work" remote add origin "$remote"; }
find "$work" -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf {} +
cp -r results/. "$work/"
cd "$work" || exit 1
git add -A
git -c user.name=github-actions -c user.email=41898282+github-actions[bot]@users.noreply.github.com commit -q -m "v$version: $verdict"
git push -q origin win7-results
[ "$verdict" = passed ]
