FROM ubuntu:24.04
RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      bash procps psmisc coreutils findutils grep sed gawk vim-tiny less nano curl ca-certificates \
 && rm -rf /var/lib/apt/lists/* \
 && (userdel --remove ubuntu || true) \
 && useradd --uid 1000 --create-home --home-dir /home/student --shell /bin/bash student \
 && chown student:student /home/student
USER 1000:1000
WORKDIR /home/student
ENV HOME=/home/student
CMD ["sleep", "infinity"]
