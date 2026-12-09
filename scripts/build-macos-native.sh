#!/usr/bin/env bash
set -euo pipefail

# Repeatable native macOS arm64 build for Immich (server + web + plugin-core + cli + ML)
# Keeps all caches & build artifacts on /Volumes/Storage to avoid filling the internal SSD.

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_ROOT="${IMMICH_BUILD_ROOT:-/Volumes/Storage/Data/immich/build}"
RUNTIME_ROOT="${IMMICH_RUNTIME_ROOT:-/Volumes/Storage/Data/immich/native}"
BUILD_DATA="${RUNTIME_ROOT}/build-data"

NODE24_BIN="/opt/homebrew/opt/node@24/bin"
export PATH="${NODE24_BIN}:/opt/homebrew/bin:/usr/local/bin:${PATH}"

export TMPDIR="${BUILD_ROOT}/tmp"
export PNPM_HOME="${BUILD_ROOT}/cache/pnpm-home"
export npm_config_store_dir="${BUILD_ROOT}/cache/pnpm-store"
export npm_config_cache="${BUILD_ROOT}/cache/npm"
export npm_config_devdir="${BUILD_ROOT}/cache/node-gyp"
export UV_CACHE_DIR="${BUILD_ROOT}/cache/uv"
export MISE_DATA_DIR="${BUILD_ROOT}/cache/mise-data"
export MISE_CACHE_DIR="${BUILD_ROOT}/cache/mise-cache"
export MISE_TRUSTED_CONFIG_PATHS="${REPO_ROOT}/mise.toml"
export MISE_YES=1

# Include Homebrew keg-only pkgconfig dirs (e.g. libarchive, mozjpeg) required by vips-cpp
KEG_PC=""
for d in /opt/homebrew/opt/libarchive/lib/pkgconfig /opt/homebrew/opt/mozjpeg/lib/pkgconfig /opt/homebrew/opt/gettext/lib/pkgconfig /opt/homebrew/opt/icu4c*/lib/pkgconfig; do
  [ -d "$d" ] && KEG_PC="${KEG_PC:+${KEG_PC}:}${d}"
done
export PKG_CONFIG_PATH="${KEG_PC:+${KEG_PC}:}/opt/homebrew/lib/pkgconfig:/opt/homebrew/share/pkgconfig${PKG_CONFIG_PATH:+:${PKG_CONFIG_PATH}}"

mkdir -p "$TMPDIR" "$PNPM_HOME" "$npm_config_store_dir" "$npm_config_cache" "$npm_config_devdir" \
         "$UV_CACHE_DIR" "$MISE_DATA_DIR" "$MISE_CACHE_DIR" \
         "$RUNTIME_ROOT"/{server,cli,machine-learning} \
         "$BUILD_DATA"/{geodata,www,plugins/immich-plugin-core}

cd "$REPO_ROOT"

echo "==> Installing pinned mise tools (pnpm, extism-js, binaryen, extism-cli)..."
mise install --locked pnpm "github:extism/js-pdk" "github:webassembly/binaryen" "github:extism/cli" "github:jellyfin/jellyfin-ffmpeg"
mkdir -p "${RUNTIME_ROOT}/ffmpeg"
rsync -a --delete "$(mise where github:jellyfin/jellyfin-ffmpeg)/" "${RUNTIME_ROOT}/ffmpeg/"
for d in \
  "$(mise where pnpm)" \
  "$(mise where github:extism/js-pdk)" \
  "$(mise where github:webassembly/binaryen)/bin" \
  "$(mise where github:extism/cli)"; do
  [ -d "$d" ] && export PATH="${d}:${PATH}"
done

echo "==> Toolchain:"
echo "    node:      $(node -v) ($(which node))"
echo "    pnpm:      $(pnpm -v) ($(which pnpm))"
echo "    vips:      $(pkg-config --modversion vips-cpp)"
echo "    extism-js: $(which extism-js)"
echo "    wasm-opt:  $(which wasm-opt)"

echo "==> Installing workspace dependencies..."
pnpm --filter @immich/sdk --filter @immich/plugin-sdk --filter @immich/plugin-core \
     --filter immich --filter immich-web --filter @immich/cli \
     install --frozen-lockfile --store-dir "$npm_config_store_dir"

echo "==> Building @immich/sdk & @immich/plugin-sdk..."
pnpm --filter @immich/sdk build
pnpm --filter @immich/plugin-sdk build

echo "==> Building @immich/plugin-core (Extism WASM)..."
pnpm --filter @immich/plugin-core build
rsync -a --delete "${REPO_ROOT}/packages/plugin-core/dist/" "${BUILD_DATA}/plugins/immich-plugin-core/dist/"
cp "${REPO_ROOT}/packages/plugin-core/manifest.json" "${BUILD_DATA}/plugins/immich-plugin-core/manifest.json"

echo "==> Building & deploying server..."
pnpm --filter immich build
STAGE_SERVER="${BUILD_ROOT}/tmp/server-pruned"
rm -rf "$STAGE_SERVER"
pnpm --filter immich --prod --no-optional deploy "$STAGE_SERVER" --store-dir "$npm_config_store_dir"
echo "==> Rebuilding sharp against Homebrew libvips ($(pkg-config --modversion vips-cpp))..."
SHARP_FORCE_GLOBAL_LIBVIPS=true pnpm --config.verify-deps-before-run=false \
  --dir "${STAGE_SERVER}/node_modules/sharp" exec npm run build
echo "==> Verifying sharp + bcrypt + @extism/extism native bindings load cleanly..."
(
  cd "$STAGE_SERVER"
  node --input-type=module -e '
    import sharp from "sharp";
    import bcrypt from "bcrypt";
    import createPlugin from "@extism/extism";
    console.log("sharp versions:", sharp.versions);
    console.log("sharp formats (heif/jxl/webp):", Boolean(sharp.format.heif?.input?.file), Boolean(sharp.format.jxl?.input?.file), Boolean(sharp.format.webp?.input?.file));
    console.log("bcrypt hashSync ok:", bcrypt.hashSync("test", 4).startsWith("$2"));
    console.log("extism createPlugin ok:", typeof createPlugin === "function");
  '
)
rsync -a --delete "${STAGE_SERVER}/" "${RUNTIME_ROOT}/server/"
rm -rf "$STAGE_SERVER"

echo "==> Building & deploying @immich/cli..."
pnpm --filter @immich/cli build
STAGE_CLI="${BUILD_ROOT}/tmp/cli-pruned"
rm -rf "$STAGE_CLI"
pnpm --filter @immich/cli --prod --no-optional deploy "$STAGE_CLI" --store-dir "$npm_config_store_dir"
rsync -a --delete "${STAGE_CLI}/" "${RUNTIME_ROOT}/cli/"
rm -rf "$STAGE_CLI"
ln -sf ../../cli/bin/immich "${RUNTIME_ROOT}/server/bin/immich"

echo "==> Building & deploying static web UI..."
pnpm --filter immich-web build
rsync -a --delete "${REPO_ROOT}/web/build/" "${BUILD_DATA}/www/"

echo "==> Building machine-learning venv (Python 3.13 + CoreML ORT)..."
(
  cd "${REPO_ROOT}/machine-learning"
  UV_PROJECT_ENVIRONMENT="${RUNTIME_ROOT}/machine-learning/.venv" \
    uv sync --python /opt/homebrew/bin/python3.13 --extra cpu --no-dev --frozen
  rsync -a --delete "${REPO_ROOT}/machine-learning/immich_ml/" "${RUNTIME_ROOT}/machine-learning/immich_ml/"
  cp "${REPO_ROOT}/machine-learning/scripts/healthcheck.py" "${RUNTIME_ROOT}/machine-learning/healthcheck.py"
)

GIT_REF="$(git describe --tags --always --dirty)"
GIT_COMMIT="$(git rev-parse HEAD)"
cat > "${RUNTIME_ROOT}/build-meta.env" <<METAEOF
IMMICH_SOURCE_REF=${GIT_REF}
IMMICH_SOURCE_COMMIT=${GIT_COMMIT}
IMMICH_REPOSITORY=mvulin11/immich
IMMICH_REPOSITORY_URL=https://github.com/mvulin11/immich
METAEOF

echo "==> Native macOS build complete (${GIT_REF} @ ${GIT_COMMIT:0:9}) -> ${RUNTIME_ROOT}"
