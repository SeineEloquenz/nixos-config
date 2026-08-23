#!/bin/bash
read -p "Enter hostname: " hostname
read -p "Is $hostname a new system? (y/n): " isNew && [[ $isNew == [yY] || $isNew == [nN] ]] || exit 1
echo "Setting up Nix channel..."
sudo nix-channel --add https://nixos.org/channels/nixos-unstable nixos
sudo nix-channel --update

echo "Setting up configuration"
pushd ~/.dotfiles
mkdir -p ./hosts/$hostname

# Ensure configuration is set up on new machines
if [[ $isNew == [yY] ]];
then
  cp /etc/nixos/configuration.nix ./hosts/$hostname
  cp /etc/nixos/hardware-configuration.nix ./hosts/$hostname
  read -p "Default configuration was copied to hosts folder. Setup your system now in a separate shell and continue afterwards (y/n): " confirm && [[ $confirm == [yY] || $confirm == [yY][eE][sS] ]] || exit 1

  read -p "Now add your host to flake.nix. Understood? (y/n): " confirm && [[ $confirm == [yY] || $confirm == [yY][eE][sS] ]] || exit 1
  nano ./flake.nix
fi
popd

# Ensures sops is set up correctly
read -p "Log into the password manager in the upcoming prompts. Understood? (y/n): " confirm && [[ $confirm == [yY] || $confirm == [yY][eE][sS] ]] || exit 1
nix-shell bootstrap.nix --run "bash ~/.dotfiles/setup-sops.sh"

echo "Applying system configuration"
sudo nixos-rebuild switch --flake ".#$hostname"

echo "Changing upstream to ssh url"
git remote set-url origin git@github.com:SeineEloquenz/nixos-config.git

echo "System set up, you might need to reboot for everything to work correctly"
