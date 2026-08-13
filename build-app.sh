#!/bin/sh
set -e
cd "$(dirname "$0")"
swift build -c release
cp .build/release/Sweep "Sweep.app/Contents/MacOS/Sweep"
echo "Built. Run with: open Sweep.app"
