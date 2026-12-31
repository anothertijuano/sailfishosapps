#!/usr/bin/env bash
# Reference build script for Sailfish OS apps. Runs inside the Sailfish OS
# Platform SDK container (as the mersdk user). The `coderus/github-sfos-build`
# action wraps exactly this flow, so most apps can use the template workflow
# directly and never need this script.
#
# Builds the RPM for SDK_TARGET and copies the results into OUT.
set -euo pipefail

SDK_TARGET="${SDK_TARGET:-SailfishOS-5.2.0.15-aarch64}"
OUT="${OUT:-/output}"

mb2 -t "$SDK_TARGET" --no-fix-version build

mkdir -p "$OUT"
cp -v RPMS/*.rpm "$OUT"/
