#!/bin/sh
# Runs after the package is installed or upgraded.
#   deb: configure [old-version]    rpm: 1 = install, 2 = upgrade
set -e

if ! getent passwd yfs-storage-api >/dev/null; then
	useradd --system --user-group --no-create-home \
		--home-dir /var/lib/yfs-storage-api --shell /usr/sbin/nologin \
		yfs-storage-api
fi

upgrade=false
case "$1" in
configure) [ -z "$2" ] || upgrade=true ;;
2) upgrade=true ;;
esac

# There is no systemd to talk to in a container or an image build.
if [ -d /run/systemd/system ]; then
	systemctl daemon-reload
	if $upgrade; then
		systemctl try-restart yfs-storage-api.service || true
	fi
fi

if ! $upgrade; then
	cat <<'MSG'
yfs-storage-api is installed but not started. To start it:
  1. Replace the CHANGE_ME values in /etc/yfs-storage-api/env
  2. Give the service its storage directory:
     install -d -o yfs-storage-api -g yfs-storage-api -m 0750 /data
  3. systemctl enable --now yfs-storage-api
MSG
fi
