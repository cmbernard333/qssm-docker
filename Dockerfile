# build stage for compiling qss-m
FROM ubuntu:26.04 AS build

ARG REPO_URL
ARG REPO_TAG

WORKDIR /build
RUN  apt update \
  && apt install -y --no-install-recommends git g++ make python3 \
  build-essential \
  ca-certificates \
  pkg-config \
  libsdl3-dev \
  libcurl4-openssl-dev \
  libgnutls28-dev \
  zlib1g-dev \
  libgl-dev \
  libopusfile-dev \
  libopus-dev \
  libvorbis-dev \
  libogg-dev \
  libmad0-dev \
  # optional libs
  libflac-dev \
  libmpg123-dev \
  libvorbisidec-dev \
  libmikmod-dev \
  libxmp-dev \
  libmodplug-dev \
  # tools
  zip \
  unzip \
  && rm -rf /var/lib/apt/lists/*

# So we can use bash arrays (default /bin/sh doesn't support this)
SHELL ["/bin/bash","-c"]

# Clone the repository
RUN true \
    && test -n "$REPO_URL" && test -n "$REPO_TAG" \
    && git clone --depth 1 --branch "$REPO_TAG" "$REPO_URL" qss-m

WORKDIR /build/qss-m

# Build QSS-M and unzip the final
RUN bash build-linux.sh
RUN mkdir -p Quake/release && unzip -d Quake/release Quake/QSS-M-l64.zip

# Install qssm
ENV INSTALL_DIR=/usr/local/games/quake
COPY docker-files/quake-server.sh /usr/local/bin/quake-server
RUN true \
    && COPY_PATTERNS=(\
        Quake/release/LICENSE.txt \
        Quake/release/quakespasm.pak \
        Quake/release/qssm.pak \
        Quake/release/gamecontrollerdb.txt \
        Quake/release/QSS-M-Revision.txt \
        Quake/release/QSS-M-l64 \
    ) \
    && mkdir -p "$INSTALL_DIR" \
    && cp "${COPY_PATTERNS[@]}" "$INSTALL_DIR/" \
    && bin_path=/usr/local/bin/quake-server \
    && chmod a+x $bin_path \
    && sed -i "s|INSTALL_DIR|${INSTALL_DIR}|" $bin_path

# Final stage for running the quake server
# Copies over everything /usr/local
FROM ubuntu:26.04
RUN apt update && apt install -y --no-install-recommends \
    bash \
    ca-certificates \
    gosu \
    libgl1 \
    libgnutls30t64 \
    libcurl4t64 \
    libsdl3-0 \
    # TODO: compile out sound since we don't use it
    libopusfile0 \
    libopus0 \
    libvorbisfile3 \
    # TODO: compile out mpeg since server doesn't use it
    libmad0 \
    && rm -rf /var/lib/apt/lists/*
COPY --from=build /usr/local /usr/local/

# Environment variables used to map host UID/GID to internal
# user used to launch odamex-server
ENV QUAKE_UID= \
    QUAKE_GID=

# TODO: Launch using TINO
COPY --from=ghcr.io/oksyd/tino:latest /sbin/tino /sbin/tino
COPY ./docker-files/entrypoint.sh /
RUN chmod +x /entrypoint.sh
EXPOSE 26000/udp
ENTRYPOINT [ "/sbin/tino", "-g", "-s", "--", "/entrypoint.sh" ]
