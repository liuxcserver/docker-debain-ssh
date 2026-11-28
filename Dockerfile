FROM debian:bookworm-slim

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && \
    apt-get install -y --no-install-recommends openssh-server sudo passwd && \
    rm -rf /var/lib/apt/lists/* && \
    mkdir -p /run/sshd && \
    ssh-keygen -A

# 创建 app 用户（UID/GID 1000），并授予免密 sudo
ARG APP_UID=1000
ARG APP_GID=1000
RUN groupadd -g ${APP_GID} app 2>/dev/null || true && \
    useradd -m -u ${APP_UID} -g ${APP_GID} -s /bin/bash app && \
    echo "app ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/app && \
    chmod 0440 /etc/sudoers.d/app

# sshd 配置：改端口 2222、禁止 root 登录、只允许 app 登录
RUN sed -i 's/^#\?Port .*/Port 2222/' /etc/ssh/sshd_config && \
    sed -i 's/^#\?PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config && \
    echo "AllowUsers app" >> /etc/ssh/sshd_config && \
    echo "PasswordAuthentication yes" >> /etc/ssh/sshd_config

# 入口脚本：启动前用环境变量设置 app 的密码
RUN printf '#!/bin/sh\nif [ -n "$APP_PASSWORD" ]; then echo "app:$APP_PASSWORD" | chpasswd; fi\nexec /usr/sbin/sshd -D -e\n' > /entrypoint.sh && \
    chmod +x /entrypoint.sh

EXPOSE 2222

ENTRYPOINT ["/entrypoint.sh"]
