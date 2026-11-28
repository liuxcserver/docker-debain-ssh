FROM debian:bookworm-slim

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && \
    apt-get install -y --no-install-recommends openssh-server sudo passwd && \
    rm -rf /var/lib/apt/lists/* && \
    mkdir -p /run/sshd && \
    ssh-keygen -A

# 允许 root 登录并设置默认密码为 root
RUN echo "root ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/root && \
    chmod 0440 /etc/sudoers.d/root && \
    echo "root:root" | chpasswd

# 确保 SSH 配置正确（启用 root 登录）
RUN sed -i 's/^#\?Port .*/Port 2222/' /etc/ssh/sshd_config && \
    sed -i 's/^#\?PermitRootLogin.*/PermitRootLogin yes/' /etc/ssh/sshd_config && \
    sed -i '/^AllowUsers/d' /etc/ssh/sshd_config && \
    echo "PasswordAuthentication yes" >> /etc/ssh/sshd_config

# 入口脚本：优先使用 ROOT_PASSWORD 环境变量，未设置时保持默认密码 root
RUN printf '#!/bin/sh\nset -e\nif [ -n "$ROOT_PASSWORD" ]; then echo "root:$ROOT_PASSWORD" | chpasswd; else echo "INFO: Using default root password." >&2; fi\nexec /usr/sbin/sshd -D -e\n' > /entrypoint.sh && \
    chmod +x /entrypoint.sh

EXPOSE 2222

ENTRYPOINT ["/entrypoint.sh"]