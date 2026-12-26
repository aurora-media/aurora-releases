# Aurora in a container: the published Linux build plus FFmpeg.
#
#   docker build -t aurora https://github.com/aurora-media/aurora-releases.git
#
# Nothing is compiled. It downloads the same archive the releases page offers,
# for amd64 or arm64, whichever this machine is.
FROM alpine:3.21
ARG VERSION=v0.5.0
ARG TARGETARCH
RUN apk add --no-cache ffmpeg mkvtoolnix tzdata ca-certificates \
 && case "${TARGETARCH:-$(apk --print-arch)}" in \
      amd64|x86_64)  a=x86_64 ;; \
      arm64|aarch64) a=arm64 ;; \
      *) echo "Aurora is built for amd64 and arm64 only"; exit 1 ;; \
    esac \
 && mkdir /app \
 && wget -qO /tmp/aurora.tar.gz "https://github.com/aurora-media/aurora-releases/releases/download/${VERSION}/aurora-${VERSION}-linux-${a}.tar.gz" \
 && tar xzf /tmp/aurora.tar.gz -C /app --strip-components=1 \
 && rm /tmp/aurora.tar.gz

# Everything Aurora writes: database, artwork, transcode cache. Media is mounted
# separately, and read-only.
VOLUME /data
EXPOSE 8096
# AURORA_MANAGED turns the in-app update button into an explanation: replacing
# the binary inside a container lasts until the container is recreated.
ENV AURORA_ADDR=:8096 AURORA_DATA=/data AURORA_WEB=/app/web AURORA_MANAGED=docker
HEALTHCHECK --interval=30s --timeout=5s --start-period=20s \
  CMD wget -qO- http://127.0.0.1:8096/api/version >/dev/null || exit 1
ENTRYPOINT ["/app/aurora"]
