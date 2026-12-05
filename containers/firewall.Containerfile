FROM alpine:3.21
RUN apk add --no-cache \
    iptables \
    iproute2 \
    tcpdump \
    bash \
    conntrack-tools
WORKDIR /app
CMD ["sleep", "infinity"]
