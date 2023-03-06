#!/bin/sh
color='\033[0;32m'
nocolor='\033[0m'
pwd=$(dirname "$0")
if [ "$1" == "-c" ]; then
  arg="--option extra-substituters $CACHE_URL"
  echo -e "${color}Syncing $CACHE_HOST from upstream...$nocolor"
  packages=$(nixos-rebuild dry-build --flake . |& sed '0,/^these .* paths will be fetched .*$/d')
  if [ "$packages" != "" ]; then
    nix copy --from https://cache.nixos.org --to ssh://$CACHE_HOST $packages
  else
    echo -e "${color}Nothing to sync.${nocolor}"
  fi
  echo -e "${color}Finished.$nocolor"
else
  arg=""
fi
pushd $DOTFILES_DIR > /dev/null
  echo -e "${color}Rebuilding system...$nocolor"
  nixos-rebuild build $arg --flake . && sudo nixos-rebuild switch --flake .
  echo -e "${color}Finished.$nocolor"
  if [ "$1" == "-c" ]; then
    echo -e "${color}Syncing built packages to $CACHE_HOST...$nocolor"
    sh $pwd/cache-system.sh
    echo -e "${color}Finished.$nocolor"
  fi
popd > /dev/null
