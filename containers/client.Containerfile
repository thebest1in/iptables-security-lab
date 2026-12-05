FROM alpine:3.21
RUN apk add --no-cache \
    curl \
    nmap \
    iputils \
    iproute2 \
    tcpdump \
    bash \
    netcat-openbsd
WORKDIR /app
CMD ["sleep", "infinity"]
