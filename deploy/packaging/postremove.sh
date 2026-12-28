#!/bin/sh
# Runs after the package is removed. The stored files, the
# state in /var/lib/yfs-storage-api and their owner are kept on purpose.
set -e

if [ -d /run/systemd/system ]; then
	systemctl daemon-reload || true
fi
