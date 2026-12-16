#!/usr/bin/env bash
set -euo pipefail

# Flutter 3.44 needs this import. Its replacement (material_ui) requires 3.47.
# Retain fatal infos for every other diagnostic, including other deprecations.
dart analyze --format=machine | awk -F '|' \
  -v legacy="'package:flutter/material.dart' is deprecated" '
    $1 == "INFO" && $3 == "DEPRECATED_MEMBER_USE" && index($8, legacy) == 1 {
      material++
      next
    }
    { print; failed = 1 }
    END {
      if (material) print "Flutter Material compatibility imports:", material
      exit failed
    }
  '
