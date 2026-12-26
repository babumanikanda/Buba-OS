#!/usr/bin/env bash
# Publishes an ISO that "Build ISO" has already made and somebody has tested. Nothing is built here.
#   tools/release.sh VERSION RUN      RUN is the number of the Build ISO run
# It makes a GitHub release with the ISO in parts, because a file there must be smaller than 2 GB,
# and a GitHub package that holds the ISO in one piece. .github/workflows/release.yml runs it.
set -euo pipefail
version=${1:?"version, for example 1.0-beta"}
run=${2:?"number of the Build ISO run"}
: "${GITHUB_REPOSITORY:?owner/name}"
export GH_REPO=$GITHUB_REPOSITORY
[[ $version =~ ^[0-9]+(\.[0-9]+)+(-[a-z0-9.]+)?$ ]] || { echo "This is not a version: $version"; exit 1; }
[[ $run =~ ^[0-9]+$ ]] || { echo "This is not the number of a run: $run"; exit 1; }

source=$(cd "$(dirname "$0")/.." && pwd)
iso=buba-os-x86_64.iso
tag=v$version
package=${REGISTRY:-ghcr.io}/${GITHUB_REPOSITORY,,}
out=$(mktemp -d "${RUNNER_TEMP:-/tmp}/release.XXXX")
cd "$out"

echo "== The ISO of run $run"
info=$(gh run view "$run" --json workflowName,conclusion,headSha)
[ "$(jq -r '.workflowName + " " + .conclusion' <<<"$info")" = "Build ISO success" ] || { echo "Not a finished Build ISO run: $info"; exit 1; }
commit=$(jq -r .headSha <<<"$info")
gh run download "$run" --name buba-os-iso
sha256sum -c SHA256SUMS
sum=$(cut -c1-64 SHA256SUMS)
echo "Built from $commit"

# GitHub lets a workflow make a tag only on a commit whose workflow files are those of the default branch. So the tag
# goes on the commit that is checked out here, and that must hold the same system as the image: only texts and tools may differ.
here=$(git -C "$source" rev-parse HEAD)
git -C "$source" cat-file -e "$commit^{commit}" 2>/dev/null || git -C "$source" fetch -q --depth 1 origin "$commit"
changed=$(git -C "$source" diff --name-only "$commit" "$here" -- flake.nix flake.lock nixos shell bin hypr config login session systemd wallpapers)
[ -z "$changed" ] || { echo "Changed since this image was built. Build and test a new one first:"; echo "$changed"; exit 1; }

echo "== Package $package"
stored() { oras manifest fetch ${REGISTRY:+--plain-http} "$package:$version" 2>/dev/null | jq -r '.layers[0].digest'; }
if [ "$(stored || true)" = "sha256:$sum" ]; then
    echo "It holds this ISO already."
else
    oras push ${REGISTRY:+--plain-http} "$package:$version,latest" --artifact-type application/vnd.buba-os.iso \
        --annotation "org.opencontainers.image.title=Buba OS $version" \
        --annotation "org.opencontainers.image.description=Buba OS $version, a bootable Linux system with a glass desktop. Get the ISO file with: oras pull $package:$version" \
        --annotation "org.opencontainers.image.version=$version" \
        --annotation "org.opencontainers.image.source=https://github.com/$GITHUB_REPOSITORY" \
        --annotation "org.opencontainers.image.revision=$commit" \
        "$iso:application/vnd.efi.iso" SHA256SUMS:text/plain
    [ "$(stored)" = "sha256:$sum" ] || { echo "The package holds something else: $(stored)"; exit 1; }
fi

echo "== Release $tag"
split -b 1900M -a 3 --numeric-suffixes=1 "$iso" "$iso."
sha256sum "$iso" "$iso".0* >SHA256SUMS
python3 -m zipfile -c buba-check.zip "$source/tools/windows/buba-check.cmd" "$source/tools/windows/buba-check.ps1"
sed -e "s|@VERSION@|$version|g" -e "s|@SHA256@|$sum|g" -e "s|@COMMIT@|$commit|g" -e "s|@PACKAGE@|$package|g" \
    -e "s|@REPOSITORY@|$GITHUB_REPOSITORY|g" "$source/docs/release-notes.md" >notes.md
files=("$iso".0* SHA256SUMS buba-check.zip)
if gh release view "$tag" >/dev/null 2>&1; then
    gh release edit "$tag" --notes-file notes.md
    gh release upload "$tag" "${files[@]}" --clobber
else
    kind=()
    [[ $version != *-* ]] || kind=(--prerelease)
    gh release create "$tag" --target "$here" "${kind[@]}" --title "Buba OS ${version/-/ }" --notes-file notes.md "${files[@]}"
fi

echo "== Download it again and compare"
again=$(for part in "$iso".0*; do gh release download "$tag" --pattern "$part" --output -; done | sha256sum | cut -c1-64)
[ "$again" = "$sum" ] || { echo "The release does not give the same ISO: $again"; exit 1; }
echo "Good: the joined parts have SHA-256 $sum"
