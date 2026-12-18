# ==========================================
# Build stage
# ==========================================
FROM golang:1.24.2-alpine AS builder

ARG MINIO_VERSION=RELEASE.2025-04-22T22-12-26Z
ARG MC_VERSION=RELEASE.2025-04-16T18-13-26Z

ENV CGO_ENABLED=0

RUN apk add --no-cache \
    git \
    bash \
    ca-certificates

# Build MinIO server
WORKDIR /src/minio

RUN git clone --depth 1 \
    --branch "${MINIO_VERSION}" \
    https://github.com/minio/minio.git .

RUN VERSION="$(echo "${MINIO_VERSION#RELEASE.}" \
    | sed 's/T\([0-9][0-9]\)-\([0-9][0-9]\)-/T\1:\2:/')" && \
    go build \
    -trimpath \
    -tags kqueue \
    -ldflags="$(MINIO_RELEASE=RELEASE go run buildscripts/gen-ldflags.go "${VERSION}")" \
    -o /out/minio .

# Build MinIO Client (mc)
WORKDIR /src/mc

RUN git clone --depth 1 \
    --branch "${MC_VERSION}" \
    https://github.com/minio/mc.git .

RUN go build \
    -trimpath \
    -ldflags="-s -w" \
    -o /out/mc .

# ==========================================
# Prepare runtime dependencies
# ==========================================
FROM registry.access.redhat.com/ubi9/ubi-minimal:9 AS runtime-base

RUN microdnf install -y curl-minimal ca-certificates \
    && microdnf clean all

# ==========================================
# Final runtime image
# ==========================================
FROM runtime-base

ARG MINIO_VERSION=RELEASE.2025-04-22T22-12-26Z

LABEL name="MinIO" \
      version="${MINIO_VERSION}" \
      release="${MINIO_VERSION}" \
      org.opencontainers.image.source="https://github.com/minio/minio" \
      org.opencontainers.image.version="${MINIO_VERSION}" \
      org.opencontainers.image.licenses="AGPL-3.0"

ENV MINIO_ACCESS_KEY_FILE=access_key \
    MINIO_SECRET_KEY_FILE=secret_key \
    MINIO_ROOT_USER_FILE=access_key \
    MINIO_ROOT_PASSWORD_FILE=secret_key \
    MINIO_KMS_SECRET_KEY_FILE=kms_master_key \
    MINIO_UPDATE_MINISIGN_PUBKEY=RWTx5Zr1tiHQLwG9keckT0c45M3AGeHD6IvimQHpyRywVWGbP1aVSGav \
    MINIO_CONFIG_ENV_FILE=config.env \
    MC_CONFIG_DIR=/tmp/.mc

COPY --from=builder /out/minio /usr/bin/minio
COPY --from=builder /out/mc /usr/bin/mc

COPY --from=builder /src/minio/dockerscripts/docker-entrypoint.sh /usr/bin/docker-entrypoint.sh

COPY --from=builder /src/minio/LICENSE /licenses/LICENSE
COPY --from=builder /src/minio/CREDITS /licenses/CREDITS
COPY --from=builder /src/mc/LICENSE /licenses/MC-LICENSE

RUN chmod 755 \
    /usr/bin/minio \
    /usr/bin/mc \
    /usr/bin/docker-entrypoint.sh \
    && mkdir -p /data

EXPOSE 9000

VOLUME ["/data"]

ENTRYPOINT ["/usr/bin/docker-entrypoint.sh"]

CMD ["minio"]