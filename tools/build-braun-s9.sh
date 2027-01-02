#!/usr/bin/env bash
# Reproducible cross-build script for S9+ optimized braun (AF + 2D Subject Focus Tracking).
# Usage:
#   ./build-braun-s9.sh /path/to/phonewave/services/camera/braun
set -euo pipefail

BRAUN_DIR="${1:?usage: $0 <path-to-phonewave/services/camera/braun>}"
LINKER="${AARCH64_LINKER:-$(command -v aarch64-linux-gnu-gcc || echo /opt/homebrew/bin/aarch64-linux-gnu-gcc)}"
AR_BIN="${AARCH64_AR:-$(command -v aarch64-linux-gnu-ar || echo /opt/homebrew/bin/aarch64-linux-gnu-ar)}"

export CARGO_TARGET_AARCH64_UNKNOWN_LINUX_GNU_LINKER="$LINKER"
export CC_aarch64_unknown_linux_gnu="$LINKER"
export AR_aarch64_unknown_linux_gnu="$AR_BIN"

cd "$BRAUN_DIR"
rustup target add aarch64-unknown-linux-gnu >/dev/null
cargo test --lib --no-run --target aarch64-unknown-linux-gnu
cargo build --release --bins --target aarch64-unknown-linux-gnu
ls -lh target/aarch64-unknown-linux-gnu/release/braun target/aarch64-unknown-linux-gnu/release/braunctl
