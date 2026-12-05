FROM alpine:3.21
RUN apk add --no-cache \
    python3 \
    iputils \
    iproute2 \
    tcpdump \
    bash \
    netcat-openbsd
WORKDIR /app
COPY server.py /app/server.py
CMD ["python3", "/app/server.py"]
