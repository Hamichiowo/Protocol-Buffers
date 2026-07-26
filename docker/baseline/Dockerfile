FROM debian:bookworm-slim

ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update \
    && apt-get install -y --no-install-recommends bash ca-certificates curl unzip python3 sed \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /compat
COPY scripts/check-protoc-compatibility.sh /usr/local/bin/check-protoc-compatibility.sh
RUN chmod +x /usr/local/bin/check-protoc-compatibility.sh

ENTRYPOINT ["/usr/local/bin/check-protoc-compatibility.sh"]
CMD ["--single", "3.14.0", "baseline"]
