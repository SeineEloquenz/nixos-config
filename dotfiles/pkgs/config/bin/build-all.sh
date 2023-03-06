#!/bin/sh
pwd=$(pwd -P)
hosts=$(ls /hosts)
for host in $hosts
do
	sh $pwd/build-system.sh $host $1
done
