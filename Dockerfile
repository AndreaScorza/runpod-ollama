ARG OLLAMA_VERSION=0.40.26
ARG BASE_IMAGE=ollama/ollama:${OLLAMA_VERSION}
FROM ${BASE_IMAGE}

# Installing openssh-server generates host keys. Delete them in the same layer,
# otherwise every pod (and anyone who pulls the image) would share them.
RUN apt-get update \
 && apt-get install -y --no-install-recommends openssh-server curl ca-certificates \
 && rm -rf /var/lib/apt/lists/* /etc/ssh/ssh_host_*

COPY sshd.conf /etc/ssh/sshd_config.d/00-pod.conf
COPY --chmod=755 start.sh /start.sh

# Loopback only: Ollama has no authentication, so it is reached through SSH.
ENV OLLAMA_HOST=127.0.0.1:11434 \
    OLLAMA_CONTEXT_LENGTH=32768 \
    OLLAMA_KEEP_ALIVE=-1

EXPOSE 22
ENTRYPOINT ["/start.sh"]
