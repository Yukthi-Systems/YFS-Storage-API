VERSION ?= $(shell git describe --tags --always --dirty 2>/dev/null || echo dev)

.PHONY: build test lint vulncheck snapshot clean

build: ## Build bin/yfs-storage-api
	CGO_ENABLED=0 go build -trimpath -ldflags "-s -w -X main.version=$(VERSION)" -o bin/yfs-storage-api ./cmd/server

test:
	go test -race ./...

lint: ## Check formatting, go.mod and vet; changes nothing
	@files="$$(gofmt -l cmd internal)"; if [ -n "$$files" ]; then echo "run gofmt on:"; echo "$$files"; exit 1; fi
	go mod tidy -diff
	go vet ./...

vulncheck:
	go run golang.org/x/vuln/cmd/govulncheck@v1.11.0 ./...

snapshot: ## Build the release files into dist/ without publishing (needs goreleaser and syft)
	goreleaser release --snapshot --clean

clean:
	rm -rf bin dist
