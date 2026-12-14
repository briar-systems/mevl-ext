# syntax=docker/dockerfile:1
# build the tool, then copy it into a small image
ARG GO_VERSION=1.22
FROM golang:${GO_VERSION}-alpine AS build

LABEL org.opencontainers.image.source="https://example.com/team/sync#readme"
LABEL maintainer='dev@example.com'

ENV CGO_ENABLED=0 \
    GOFLAGS="-trimpath -mod=readonly"
WORKDIR /src

COPY go.mod go.sum ./
RUN go mod download            # the modules are their own layer
COPY . .
RUN --mount=type=cache,target=/root/.cache/go-build \
    go build -ldflags "-s -w -X main.version=$VERSION" -o /out/sync ./cmd/sync \
    && echo "built for $TARGETOS/${TARGETARCH:-amd64}" \
    && echo 'a $LITERAL in single quotes'

FROM alpine:3.19
RUN apk add --no-cache ca-certificates tzdata && adduser -D -u 1000 sync
ENV USER=sync HOME=/home/$USER
COPY --from=build --chown=sync:sync /out/sync /usr/local/bin/sync
ADD https://example.com/ca.pem#pin /etc/ssl/extra.pem

USER sync
VOLUME ["/data"]
EXPOSE 8080/tcp 9090
STOPSIGNAL SIGTERM
SHELL ["/bin/sh", "-c"]
HEALTHCHECK --interval=30s --timeout=3s CMD wget -qO- http://localhost:8080/health || exit 1
ONBUILD RUN echo "run as a base image"

ENTRYPOINT ["/usr/local/bin/sync"]
CMD ["--listen", ":8080", "--data", "/data"]
