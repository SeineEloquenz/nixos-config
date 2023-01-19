#!/bin/sh
result="${HOME}/.dotfiles/secrets/networks"
echo result
if [ "$2" = -s ]; then
	result="${result}/$(hostname)/$1"
else
	result="${result}/$1"
fi
result="${result}.nmconnection"
sudo grep -v '^[[:space:]]*$' /etc/NetworkManager/system-connections/$1.nmconnection > $result
sops -e -i $result
