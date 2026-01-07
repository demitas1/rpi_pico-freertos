cmake_minimum_required(VERSION 3.13)

# Pico SDK の初期化（project()の前に必要）
include($ENV{PICO_SDK_PATH}/pico_sdk_init.cmake)

# FreeRTOS Kernel のパス設定（pico_sdk_init()の前に必要）
set(FREERTOS_KERNEL_PATH $ENV{FREERTOS_KERNEL_PATH})

# FreeRTOSConfig.h の場所を指定（重要！）
set(FREERTOS_CONFIG_FILE_DIRECTORY ${CMAKE_CURRENT_SOURCE_DIR})

# FreeRTOS Kernel のインポート
include(${FREERTOS_KERNEL_PATH}/portable/ThirdParty/GCC/RP2040/FreeRTOS_Kernel_import.cmake)

project(led_blink C CXX ASM)

set(CMAKE_C_STANDARD 11)
set(CMAKE_CXX_STANDARD 17)

# Pico SDK の初期化
pico_sdk_init()

# 実行ファイルの定義
add_executable(led_blink
    main.c
)

# ライブラリのリンク
# FreeRTOS-Kernel-Static: カーネルが静的メモリを提供
target_link_libraries(led_blink
    pico_stdlib
    FreeRTOS-Kernel-Heap4
    FreeRTOS-Kernel-Static
)

# USB経由のstdio出力を有効化（UART無効）
pico_enable_stdio_usb(led_blink 1)
pico_enable_stdio_uart(led_blink 0)

# UF2ファイル等の生成
pico_add_extra_outputs(led_blink)
