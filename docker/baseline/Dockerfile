FROM debian:bookworm-slim

ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update \
    && apt-get install -y --no-install-recommends bash ca-certificates curl unzip python3 sed \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /lab
COPY scripts/verify-cve-2021-22570.sh /usr/local/bin/verify-cve-2021-22570.sh
RUN chmod +x /usr/local/bin/verify-cve-2021-22570.sh

ENTRYPOINT ["/usr/local/bin/verify-cve-2021-22570.sh"]
CMD ["--single", "3.14.0", "vulnerable"]
