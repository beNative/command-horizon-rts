#!/usr/bin/env bash
# Package the exports with the launch guide and bundled component notices.
set -euo pipefail
cd "$(dirname "$0")/.."
install -m 755 tools/launch-linux.sh build/linux/CommandHorizon.x86_64
for platform in linux windows
do
  folder="build/$platform"
  mkdir -p "$folder/docs" "$folder/assets" "$folder/audio"
  cp README.md TEST_REPORT.md ROADMAP.md ARCHITECTURE.md DEVELOPMENT_LOG.md CHANGELOG.md "$folder/"
  cp docs/*.txt docs/atlas.png "$folder/docs/"
  cp assets/UBUNTU-LICENSE.txt "$folder/assets/"
  cp audio/README.md "$folder/audio/"
  (cd build && zip -q -r "CommandHorizon-$platform-x86_64.zip" "$platform")
done
git archive --format=zip -o build/CommandHorizon-source.zip HEAD
(cd build && sha256sum CommandHorizon-*.zip > SHA256SUMS)
