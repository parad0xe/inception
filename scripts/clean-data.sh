#!/bin/sh

set -e

DATADIR="$1"

case "$DATADIR" in
	"" | "/")
		echo "invalid data directory: '$DATADIR'" >&2
		exit 1
		;;
esac

if [ -d "$DATADIR" ]; then
	docker run --rm -v "$DATADIR":/data alpine:3.23 find /data -mindepth 1 -delete
	rmdir "$DATADIR"
fi
