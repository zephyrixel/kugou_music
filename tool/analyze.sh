#!/usr/bin/env bash
set -euo pipefail

# Flutter 3.44 needs these entry points; material_ui/cupertino_ui require 3.47.
# Retain fatal infos for every other diagnostic, including other deprecations.
dart analyze --format=machine | awk -F '|' \
  -v material="'package:flutter/material.dart' is deprecated" \
  -v cupertino="'package:flutter/cupertino.dart' is deprecated" '
    $1 == "INFO" && $3 == "DEPRECATED_MEMBER_USE" &&
        (index($8, material) == 1 || index($8, cupertino) == 1) {
      compatibility++
      next
    }
    { print; failed = 1 }
    END {
      if (compatibility) print "Flutter compatibility imports:", compatibility
      exit failed
    }
  '
