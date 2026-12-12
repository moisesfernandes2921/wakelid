#!/bin/bash
# Compila e roda os testes da lógica pura (sem XCTest; asserts próprios).
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build-test
/usr/bin/swiftc -swift-version 5 -target arm64-apple-macos14.0 src/Logic.swift tests/main.swift -o build-test/tests
build-test/tests
