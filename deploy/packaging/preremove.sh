#!/bin/sh
# Runs before the package is removed or upgraded; an upgrade keeps it running.
#   deb: remove | upgrade    rpm: 0 = remove, 1 = upgrade
set -e

case "$1" in
remove | 0)
	if [ -d /run/systemd/system ]; then
		systemctl disable --now yfs-storage-api.service || true
	fi
	;;
esac
