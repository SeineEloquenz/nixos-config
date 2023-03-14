#!/bin/sh
pwd=$(dirname "$0")
hosts=$(ls $DOTFILES_DIR/hosts)
for host in $hosts
do
	sh $pwd/build-system.sh $host $1
done
