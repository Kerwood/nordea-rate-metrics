registry := "kerwood/nordea-rate-metrics"

[private]
default:
	@just --list

build version="latest":
  docker buildx build --platform linux/amd64,linux/arm64 -t {{registry}}:{{version}} --push .
