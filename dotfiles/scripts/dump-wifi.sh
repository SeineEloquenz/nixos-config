#!/bin/sh
sudo grep -v '^[[:space:]]*$' /etc/NetworkManager/system-connections/$1.nmconnection
