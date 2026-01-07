#!/bin/bash
# Raspberry Pi Pico 依存関係セットアップスクリプト
# pico-sdk と FreeRTOS-Kernel をクローンする

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "=== Raspberry Pi Pico 依存関係のセットアップ ==="

# pico-sdk
if [ -d "pico-sdk" ]; then
    echo "[SKIP] pico-sdk already exists"
else
    echo "[CLONE] pico-sdk..."
    git clone --depth 1 https://github.com/raspberrypi/pico-sdk.git
    cd pico-sdk
    git submodule update --init
    cd ..
fi

# FreeRTOS-Kernel (SMP対応)
if [ -d "FreeRTOS-Kernel" ]; then
    echo "[SKIP] FreeRTOS-Kernel already exists"
else
    echo "[CLONE] FreeRTOS-Kernel..."
    git clone --depth 1 https://github.com/FreeRTOS/FreeRTOS-Kernel.git
fi

echo ""
echo "=== セットアップ完了 ==="
echo "pico-sdk:        $SCRIPT_DIR/pico-sdk"
echo "FreeRTOS-Kernel: $SCRIPT_DIR/FreeRTOS-Kernel"
