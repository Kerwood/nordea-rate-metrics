###################################################################################
## User configuration
###################################################################################
FROM rust:latest AS user

RUN update-ca-certificates

# Create appuser
ENV USER=rust
ENV UID=10001

RUN adduser \
  --disabled-password \
  --gecos "" \
  --home "/nonexistent" \
  --shell "/sbin/nologin" \
  --no-create-home \
  --uid "${UID}" \
  "${USER}"

###################################################################################
## Builder, amd64
###################################################################################
FROM --platform=linux/amd64 rust:latest AS builder-amd64

RUN apt-get update && apt-get install -y musl-tools musl-dev upx
RUN rustup target add x86_64-unknown-linux-musl
WORKDIR /workdir
COPY ./ .
RUN cargo build --target x86_64-unknown-linux-musl --release
RUN upx --best --lzma target/x86_64-unknown-linux-musl/release/nordea-rate-metrics

###################################################################################
## Builder, arm64
###################################################################################

FROM --platform=linux/arm64 rust:latest AS builder-arm64

RUN apt-get update && apt-get install -y musl-tools musl-dev upx
RUN rustup target add aarch64-unknown-linux-musl
WORKDIR /workdir
COPY ./ .
RUN cargo build --target aarch64-unknown-linux-musl --release
RUN upx --best --lzma target/aarch64-unknown-linux-musl/release/nordea-rate-metrics

###################################################################################
## Final amd64 image
###################################################################################
FROM --platform=linux/amd64 scratch AS final-amd64

COPY --from=user /etc/passwd /etc/passwd
COPY --from=user /etc/group /etc/group
COPY --from=user /etc/ssl/certs /etc/ssl/certs
COPY --from=builder-amd64 /workdir/target/x86_64-unknown-linux-musl/release/nordea-rate-metrics /nordea-rate-metrics

###################################################################################
## Final arm64 image
###################################################################################
FROM --platform=linux/arm64 scratch AS final-arm64

COPY --from=user /etc/passwd /etc/passwd
COPY --from=user /etc/group /etc/group
COPY --from=user /etc/ssl/certs /etc/ssl/certs
COPY --from=builder-arm64 /workdir/target/aarch64-unknown-linux-musl/release/nordea-rate-metrics /nordea-rate-metrics

###################################################################################
## Final image
###################################################################################
# The actual final stage — picks the right one based on TARGETARCH

FROM final-${TARGETARCH}
ENTRYPOINT ["/nordea-rate-metrics"]
