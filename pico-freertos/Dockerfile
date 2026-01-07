FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=Asia/Tokyo

# 基本ツールのインストール
RUN apt-get update && apt-get install -y \
    build-essential \
    cmake \
    ninja-build \
    git \
    wget \
    curl \
    python3 \
    python3-pip \
    pkg-config \
    libusb-1.0-0-dev \
    # デバッグ用（将来のデバッグプローブ対応）
    gdb-multiarch \
    openocd \
    # クリーンアップ
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# ARM GCC Toolchain インストール
ARG ARM_GCC_VERSION=13.3.rel1
ARG ARM_GCC_ARCHIVE=arm-gnu-toolchain-${ARM_GCC_VERSION}-x86_64-arm-none-eabi.tar.xz

RUN wget -q https://developer.arm.com/-/media/Files/downloads/gnu/${ARM_GCC_VERSION}/binrel/${ARM_GCC_ARCHIVE} \
    && tar -xf ${ARM_GCC_ARCHIVE} -C /opt \
    && rm ${ARM_GCC_ARCHIVE}

ENV PATH="/opt/arm-gnu-toolchain-${ARM_GCC_VERSION}-x86_64-arm-none-eabi/bin:${PATH}"

# picotool インストール（USB経由の書き込み・情報取得用）
# ビルド時のみpico-sdkをclone（ランタイムはボリュームマウント）
RUN git clone --depth 1 https://github.com/raspberrypi/pico-sdk.git /tmp/pico-sdk \
    && git clone --depth 1 https://github.com/raspberrypi/picotool.git /tmp/picotool \
    && mkdir /tmp/picotool/build \
    && cd /tmp/picotool/build \
    && PICO_SDK_PATH=/tmp/pico-sdk cmake .. \
    && make -j$(nproc) \
    && make install \
    && rm -rf /tmp/picotool /tmp/pico-sdk

# 環境変数
ENV PICO_SDK_PATH=/pico-deps/pico-sdk
ENV FREERTOS_KERNEL_PATH=/pico-deps/FreeRTOS-Kernel

WORKDIR /projects
