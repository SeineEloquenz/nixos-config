#!/bin/sh
pushd $DOTFILES_DIR > /dev/null
nix-copy-closure -s $CACHE_HOST result
popd > /dev/null
