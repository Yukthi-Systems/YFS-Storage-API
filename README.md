# YFS Files API

A Go storage gateway that sits in front of file storage (local disk today, S3-compatible object storage planned) and handles resumable uploads, downloads, and WOPI (Office online editing) for the YFS platform.

## What it does

- Issues short-lived, encrypted session tokens (`/sessions/*`) for upload, download, and WOPI operations — backed by Redis.
- Accepts resumable uploads via the [tus](https://tus.io/) protocol and reports results back to the Rust API via a callback.
- Serves file downloads and streaming, with CORS support for browser-based clients.
- Manages file lifecycle: stat, delete, restore, purge, copy (`/files/*`), internal-only, authenticated with an API token.
- Implements the WOPI protocol so files can be opened/edited in Office Online / Collabora, etc.
- Pluggable storage backend: `local` filesystem. S3-compatible object storage (S3, MinIO, Ceph) is planned and not available yet.

## Requirements

- Go 1.26.12+
- Redis (session store)
- A local disk path for file storage

## Running locally

1. Copy the example env file and fill in real values:
   ```bash
   cp .env-example .env
   ```
2. Start Redis (if not already running).
3. Run the server:
   ```bash
   go run ./cmd/server
   ```

The server listens on `LISTEN_ADDR` (default `:8080`). See `.env-example` for the full list of configuration options (storage driver, Redis, token encryption key, Rust API callback settings, CORS, logging, etc.).

## Installing a release

Each [release](https://github.com/Yukthi-Systems/YFS-Storage-API/releases) has `.deb` and `.rpm` packages and `.tar.gz` archives for Linux on amd64 and arm64.

```bash
sudo apt install ./yfs-storage-api_<version>_amd64.deb      # Debian, Ubuntu
sudo dnf install ./yfs-storage-api-<version>-1.x86_64.rpm   # Fedora, RHEL
```

The package installs a `yfs-storage-api` systemd service but does not start it. Replace the `CHANGE_ME` values and the callback URL in `/etc/yfs-storage-api/env`, then create the storage directory and start it:

```bash
sudo install -d -o yfs-storage-api -g yfs-storage-api -m 0750 /data
sudo systemctl enable --now yfs-storage-api
sudo tail -f /var/log/yfs-storage-api/storage-api.log
```

If the service does not start, check that log file and `journalctl -u yfs-storage-api`. Files are stored at the absolute paths the Rust API sends, by convention under `/data`. Removing the package keeps them.

To check a download against its checksum and its build provenance:

```bash
sha256sum --ignore-missing -c checksums.txt
gh attestation verify <file> --repo Yukthi-Systems/YFS-Storage-API
```

## Development

```bash
make build       # bin/yfs-storage-api
make lint test   # what CI runs
make vulncheck   # known vulnerabilities in the code's dependencies
make snapshot    # build the release files into dist/ (needs goreleaser and syft)
```

## Releasing

Versions follow [Semantic Versioning](https://semver.org/). Pushing a `v*` tag builds and publishes a GitHub release; a tag such as `v1.0.0-rc.1` becomes a pre-release.

```bash
git tag -a v1.0.0 -m "v1.0.0"
git push origin v1.0.0
```

## Deployment

Deployment is automated via [.github/workflows/build-and-deploy.yaml](.github/workflows/build-and-deploy.yaml) on every push to `main`:

1. Builds a static Linux binary: `go build -o file-gateway ./cmd/server`.
2. Copies the binary to the target server over SSH/SCP.
3. Restarts the `file-gateway` systemd service on the server.

Required GitHub Actions secrets:

- `SSH_PRIVATE_KEY` — deploy key with access to the target server
- `SERVER_IP` — target server address

To deploy manually to a server running the binary as a systemd service:

```bash
CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build -ldflags="-w -s" -o file-gateway ./cmd/server
scp file-gateway user@server:/srv/file-gateway/file-gateway.new
ssh user@server "mv /srv/file-gateway/file-gateway.new /srv/file-gateway/file-gateway && systemctl restart file-gateway"
```

Make sure the deployed environment has its own `.env` (or exported environment variables) with production values — never reuse `.env-example` values as-is.

## License

[GNU General Public License v3.0](LICENSE)
