#!/bin/sh
printf '\033c\033]0;%s\a' GodotHub
base_path="$(dirname "$(realpath "$0")")"
"$base_path/GodotHub.x86_64" "$@"
