#!/usr/bin/env bash

# Function to display usage information
usage() {
  case "$1" in
    gui)
      echo "Usage $0 gui"
      echo "  Opens the database in the keepassxc gui"
      ;;
    ls)
      echo "Usage: $0 ls"
      echo "  Lists all entries in the database."
      ;;
    mkdir)
      echo "Usage: $0 mkdir <directory>"
      echo "  Creates a new directory in the database."
      echo "  Arguments:"
      echo "    <directory>  Name of the directory to create."
      ;;
    rm)
      echo "Usage: $0 rm <entry>"
      echo "  Removes an entry from the KeePassXC database."
      echo "  Arguments:"
      echo "    <entry>  Path of the entry to remove."
      ;;
    show)
      echo "Usage: $0 show <entry>"
      echo "  Displays the value of an entry in the database."
      echo "  Arguments:"
      echo "    <entry>  Path of the entry to show."
      ;;
    add)
      echo "Usage: $0 add <entry> <value>"
      echo "  Adds a new entry to the database."
      echo "  Arguments:"
      echo "    <entry>  Path of the entry to add."
      echo "    <notes>  Value to associate with the entry. Linebreaks can be done via \\n"
      ;;
    edit)
      echo "Usage: $0 edit <entry> <value>"
      echo "  Edits the value of an existing entry in the KeePassXC database."
      echo "  Arguments:"
      echo "    <entry>  Path of the entry to edit."
      echo "    <value>  New value to update the entry with."
      ;;
    *)
      echo "Usage: $0 <command> [arguments...]"
      echo "Available commands: mkdir, rm, show, add, edit"
      echo "Use '$0 <command>' for detailed usage of each command."
      ;;
  esac
}

# Ensure that at least one argument is provided
if [ "$#" -lt 1 ]; then
  usage
  exit 1
fi

# Assign command and arguments to variables
command="$1"
entry="$2"
value="$3"

# Define the key file and database path
key_file="/home/alexa/.config/fleet"
database="secrets.kdbx"

# Switch based on the command passed as the first argument
case "$command" in
  gui)
    keepassxc --keyfile "$key_file" "$database"
    ;;
  ls)
    keepassxc-cli ls --key-file "$key_file" --no-password "$database"
    ;;
  mkdir)
    if [ -z "$entry" ]; then
      usage mkdir
      exit 1
    fi
    keepassxc-cli mkdir --key-file "$key_file" --no-password "$database" "$entry"
    ;;
  rm)
    if [ -z "$entry" ]; then
      usage rm
      exit 1
    fi
    keepassxc-cli rm --key-file "$key_file" --no-password "$database" "$entry"
    ;;
  show)
    if [ -z "$entry" ]; then
      usage show
      exit 1
    fi
    keepassxc-cli show --key-file "$key_file" --no-password --attributes notes "$database" "$entry"
    ;;
  add)
    if [ -z "$entry" ] || [ -z "$value" ]; then
      usage add
      exit 1
    fi
    keepassxc-cli add --key-file "$key_file" --no-password --notes "$value" "$database" "$entry"
    ;;
  edit)
    if [ -z "$entry" ] || [ -z "$value" ]; then
      usage edit
      exit 1
    fi
    keepassxc-cli edit --key-file "$key_file" --no-password --attributes notes "$entry" "$value"
    ;;
  *)
    echo "Unknown command: $command"
    usage
    exit 1
    ;;
esac
