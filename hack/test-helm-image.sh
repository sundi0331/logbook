#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

# The documented release and the tag being published must agree.
documented_version="$(sed -nE 's|^git clone --branch v([^ ]+) https://github\.com/sundi0331/logbook\.git$|\1|p' README.md)"
version="${1:-${documented_version}}"
if ! [[ "${version}" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z][0-9A-Za-z.-]*)?$ ]] || [[ "${documented_version}" != "${version}" ]]; then
  echo "README Helm checkout must match the release version: ${version}" >&2
  exit 1
fi

repository=ghcr.io/sundi0331/logbook
grep -Fx "docker pull ${repository}:v${version}" README.md
grep -Fx "docker pull ${repository}:${version}" README.md

render_image() {
  helm template logbook ./helmchart --show-only templates/deployment.yaml "$@" |
    sed -nE 's/^[[:space:]]*image: "([^"]+)"$/\1/p'
}

default_image="$(render_image)"
if [[ "${default_image}" != "${repository}:${version}" ]]; then
  echo "default Helm image is ${default_image}, expected ${repository}:${version}" >&2
  exit 1
fi

override_image="$(render_image --set image.repository=example.invalid/logbook --set-string image.tag=custom)"
if [[ "${override_image}" != "example.invalid/logbook:custom" ]]; then
  echo "image repository/tag override did not render correctly: ${override_image}" >&2
  exit 1
fi

echo "Verified default Helm image ${default_image} and custom override"
