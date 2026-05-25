#!/usr/bin/env bash
echo "Compressing.."
# zip was acting up
7z a pico8.zip *.json *.lua
mv pico8.zip pico8.aseprite-extension
