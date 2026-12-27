FROM alpine:3.22
ARG RCLONE_VERSION=v1.76.1
ARG RCLONE_SHA256=3eef4b7ed3f71f9d8c37ab63939caafb35f61441819bb91c53b4ce5c1181c698
RUN apk add --no-cache bash python3 jq p7zip ca-certificates tzdata curl unzip \
 && curl -fsSLO "https://downloads.rclone.org/${RCLONE_VERSION}/rclone-${RCLONE_VERSION}-linux-arm64.zip" \
 && echo "${RCLONE_SHA256}  rclone-${RCLONE_VERSION}-linux-arm64.zip" | sha256sum -c - \
 && unzip -q "rclone-${RCLONE_VERSION}-linux-arm64.zip" \
 && install -m 0755 "rclone-${RCLONE_VERSION}-linux-arm64/rclone" /usr/local/bin/rclone \
 && rm -rf "rclone-${RCLONE_VERSION}-linux-arm64" "rclone-${RCLONE_VERSION}-linux-arm64.zip" \
 && apk del curl unzip
WORKDIR /app
COPY vaultwarden-backup.sh export_vault.py alert.py entrypoint.sh /app/
RUN chmod +x /app/*.sh
ENV TZ=Europe/Brussels BACKUP_DIR=/backups SKIP_UPLOAD=0
ENTRYPOINT ["/app/entrypoint.sh"]
