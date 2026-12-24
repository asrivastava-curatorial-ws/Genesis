#!/bin/sh
# Starts Oriel.
#   oriel                      start it
#   oriel "/path/to/project"   start it with a project open
#   oriel --get-assets ...     fetch the free asset library without opening the program (--get-assets --help)
@HERE@
if [ "${1:-}" = "--get-assets" ]; then
	# Run by Oriel's own Python: none is needed on the computer.
	shift
	exec "$LIB/engine/python/bin/python3" -I "$LIB/tools/oriel_assets.py" "$@"
fi
exec "$LIB/Oriel.x86_64" "$@"
