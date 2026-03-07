FROM rust:1-bookworm

ENV DEBIAN_FRONTEND=noninteractive

# System packages required for USB access and linking
RUN apt-get update && apt-get install -y \
    build-essential \
    pkg-config \
    libusb-1.0-0-dev \
    libudev-dev \
    git \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

# Cross-compilation targets
# Pico 2 (RP2350, Cortex-M33) -- currently active
RUN rustup target add thumbv8m.main-none-eabihf
# Pico (RP2040, Cortex-M0+) -- uncomment if targeting Pico
# RUN rustup target add thumbv6m-none-eabi

# flip-link: stack overflow detection linker
RUN cargo install flip-link
# elf2uf2-rs: ELF to UF2 converter (Method A: BOOTSEL flashing)
RUN cargo install elf2uf2-rs
# probe-rs: debug probe flashing and RTT logging (Method B: Picoprobe)
# NOTE: This step takes ~30 minutes due to compilation
RUN cargo install probe-rs-tools

# Create developer user matching host UID/GID to avoid permission issues
ARG UID=1000
ARG GID=1000
RUN groupadd -g ${GID} developer && \
    useradd -m -u ${UID} -g ${GID} -G dialout,plugdev developer

# Move cargo and rustup into developer's home directory
RUN cp -r /usr/local/cargo /home/developer/.cargo && \
    cp -r /usr/local/rustup /home/developer/.rustup && \
    chown -R developer:developer /home/developer/.cargo /home/developer/.rustup

USER developer
ENV CARGO_HOME=/home/developer/.cargo
ENV RUSTUP_HOME=/home/developer/.rustup
ENV PATH="${CARGO_HOME}/bin:${PATH}"

WORKDIR /projects

CMD ["/bin/bash"]
