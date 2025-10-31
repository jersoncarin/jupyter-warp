FROM ubuntu:latest

COPY ./healthcheck /healthcheck
COPY entrypoint.sh /entrypoint.sh

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=Asia/Manila

RUN mkdir -p /tmp/runtime-cuda && \
    chown 1000:1000 /tmp/runtime-cuda

RUN apt-get update -y && apt-get upgrade -y && \
    apt-get install -y sudo openssh-server neofetch wget curl git mesa-utils nano gnupg lsb-release jq ipcalc && \
    curl -fsSL https://pkg.cloudflareclient.com/pubkey.gpg | gpg --dearmor -o /usr/share/keyrings/cloudflare-warp-archive-keyring.gpg && \
    echo "deb [signed-by=/usr/share/keyrings/cloudflare-warp-archive-keyring.gpg] https://pkg.cloudflareclient.com/ $(lsb_release -cs) main" \
        > /etc/apt/sources.list.d/cloudflare-client.list && \
    apt-get update -y && \
    apt-get install -y cloudflare-warp && \
    apt-get autoremove -y && \
    rm -rf /var/lib/apt/lists/*

RUN apt-get update && apt-get install cloudflare-warp

# Install code-server (VS Code in browser)
RUN curl -fsSL https://code-server.dev/install.sh | sh

RUN mkdir /var/run/sshd
RUN sed -i 's/#PasswordAuthentication yes/PasswordAuthentication yes/' /etc/ssh/sshd_config
RUN echo "PermitRootLogin no" >> /etc/ssh/sshd_config

RUN apt-get update && apt-get install -y python3-pip python-is-python3 python3.12-venv
RUN apt install -y software-properties-common apt-transport-https

RUN useradd -m -s /bin/bash zuna && \
    echo "zuna ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/zuna

RUN chmod +x /entrypoint.sh && \
    chmod +x /healthcheck/connected-to-warp.sh && \
    chmod +x /healthcheck/fix-host-connectivity.sh && \
    chmod +x /healthcheck/index.sh

RUN python3 -m venv /opt/venv && chown -R zuna:zuna /opt/venv

USER zuna
ENV PATH="/opt/venv/bin:$PATH"

RUN pip install --no-cache-dir jupyterlab
RUN mkdir -p /home/zuna/workspace && chmod -R 777 /home/zuna && chown -R zuna:zuna /home/zuna

# Environment variable for headless EGL rendering
ENV MUJOCO_GL=egl
WORKDIR /home/zuna/workspace

RUN mkdir -p /home/zuna/.local/share/warp && \
    echo -n 'yes' > /home/zuna/.local/share/warp/accepted-tos.txt

ENV WARP_SLEEP=2
ENV REGISTER_WHEN_MDM_EXISTS=
ENV BETA_FIX_HOST_CONNECTIVITY=
ENV WARP_ENABLE_NAT=

HEALTHCHECK --interval=15s --timeout=5s --start-period=10s --retries=3 \
  CMD /healthcheck/index.sh


# Expose code-server port
EXPOSE 9001
EXPOSE 9002
EXPOSE 9003
EXPOSE 9004
EXPOSE 9005

ENTRYPOINT ["/entrypoint.sh"]