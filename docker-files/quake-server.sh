#!/usr/bin/env bash

# Set the working directory to the Quake installation dir. This is so it can find its own files,
# like quakespasm.pak etc.
# INSTALL_DIR is replaced during image build time
cd "INSTALL_DIR"
exec "INSTALL_DIR/QSS-M-l64" "$@"
