#!/bin/sh
# Runs the engine, storage and text catalogue tests on macOS, without a simulator.
set -e
cd "$(dirname "$0")/.."
swift test "$@"
