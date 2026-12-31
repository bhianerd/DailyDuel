#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p .build
swiftc Shared/Duel.swift Tests/main.swift -o .build/LogicTests
.build/LogicTests
