FROM debian:bookworm-slim

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && \
    apt-get install -y --no-install-recommends openssh-server sudo passwd && \
    rm -rf /var/lib/apt/lists/* && \
    mkdir -p /run/sshd && \
    ssh-keygen -A

ARG APP_UID=1234
ARG APP_GID=1234
RUN groupadd -g ${APP_GID} app 2>/dev/null || true && \
    useradd -m -u ${APP_UID} -g ${APP_GID} -s /bin/bash app && \
    echo "app ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/app && \
    chmod 0440 /etc/sudoers.d/app

# 确保 SSH 配置正确
RUN sed -i 's/^#\?Port .*/Port 38722/' /etc/ssh/sshd_config && \
    sed -i 's/^#\?PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config && \
    echo "AllowUsers app" >> /etc/ssh/sshd_config && \
    echo "PasswordAuthentication yes" >> /etc/ssh/sshd_config && \

# 优化入口脚本：增加错误输出，防止静默失败
RUN printf '#!/bin/sh\nset -e\nif [ -n "$APP_PASSWORD" ]; then echo "app:$APP_PASSWORD" | chpasswd; else echo "WARNING: APP_PASSWORD is not set!" >&2; fi\nexec /usr/sbin/sshd -D -e\n' > /entrypoint.sh && \
    chmod +x /entrypoint.sh

EXPOSE 38722

ENTRYPOINT ["/entrypoint.sh"]