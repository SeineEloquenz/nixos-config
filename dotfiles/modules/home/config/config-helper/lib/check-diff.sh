color='\033[0;32m'
nocolor='\033[0m'
pwd=$(dirname "$0")
pushd $DOTFILES_DIR > /dev/null
current=$(readlink /run/current-system)
result=$(readlink ./result)
if [ "$result" == "" ]; then
	echo -e "${color}There is no \"result\" symlink in $DOTFILES_DIR. You need to build the system configuration first.${nocolor}"
elif [ "$result" == "$current" ]; then
	echo -e "${color}Closures are identical.${nocolor}"
else
	echo -e "${color}Closures differ.${nocolor}"
fi
popd > /dev/null
