# Raspberry Pi Pico 開発環境

Raspberry Pi Pico (RP2040) 用の FreeRTOS 開発環境。Docker コンテナ内でビルドを行う。

## ディレクトリ構成

```
rpi_pico/
├── README.md               # このファイル
├── CLAUDE.md               # Claude Code用ガイドライン
├── pico-deps/              # 依存関係（SDK等）
│   ├── setup.sh            # 依存関係のcloneスクリプト
│   ├── pico-sdk/           # Raspberry Pi Pico公式SDK
│   └── FreeRTOS-Kernel/    # FreeRTOS カーネル（SMP対応）
└── pico-freertos/          # FreeRTOS開発環境
    ├── Dockerfile
    ├── docker-compose.yml
    └── projects/           # プロジェクト群
        └── led-blink/      # Lチカサンプル
```

## セットアップ

### 1. 依存関係のダウンロード

```bash
cd pico-deps
./setup.sh
```

### 2. Docker イメージのビルド

```bash
cd pico-freertos
docker compose build
```

## コンテナの使い方

### インタラクティブシェルで起動

```bash
cd pico-freertos
docker compose run --rm pico-dev bash
```

### ワンライナーでコマンド実行

```bash
cd pico-freertos
docker compose run --rm pico-dev bash -c "cd /projects/led-blink/build && make"
```

### コンテナ内のディレクトリ構成

| ホスト | コンテナ |
|--------|----------|
| `pico-freertos/projects/` | `/projects/` |
| `pico-deps/` | `/pico-deps/` (読み取り専用) |

## プロジェクトのビルド

### 新規ビルド（コンテナ内）

```bash
cd /projects/led-blink
mkdir -p build && cd build
cmake ..
make -j$(nproc)
```

### リビルド（コンテナ内）

```bash
cd /projects/led-blink/build
make -j$(nproc)
```

### クリーンビルド（コンテナ内）

```bash
cd /projects/led-blink
rm -rf build
mkdir build && cd build
cmake ..
make -j$(nproc)
```

### 生成されるファイル

| ファイル | 説明 |
|----------|------|
| `led_blink.uf2` | 書き込み用バイナリ |
| `led_blink.elf` | デバッグ用ELF |
| `led_blink.bin` | 生バイナリ |

## Pico への書き込み

### 方法1: BOOTSEL + ファイルコピー

1. Pico の **BOOTSEL** ボタンを押しながら USB ケーブルを接続
2. `RPI-RP2` ドライブとしてマウントされる
3. UF2 ファイルをコピー（自動的にリブートして実行開始）

```bash
cp pico-freertos/projects/led-blink/build/led_blink.uf2 /media/$USER/RPI-RP2/
```

### 方法2: picotool（コンテナ内から）

プログラム実行中でも BOOTSEL ボタンなしで書き込み可能。

```bash
# コンテナ内で実行
picotool load -f -x /projects/led-blink/build/led_blink.uf2
```

| オプション | 説明 |
|-----------|------|
| `-f` | 実行中のデバイスを強制リブートして BOOTSEL モードへ |
| `-x` | 書き込み後に自動でプログラム実行 |

### デバイス情報の確認

```bash
# コンテナ内で実行
picotool info
```

## 新規プロジェクトの作成

`led-blink` をテンプレートとして使用：

```bash
cd pico-freertos/projects
cp -r led-blink my-project
cd my-project
rm -rf build

# CMakeLists.txt のプロジェクト名を変更
# main.c を編集
```

## ハードウェア情報

- **ボード**: Raspberry Pi Pico (RP2040)
- **CPU**: Dual-core Cortex-M0+ @ 125MHz
- **Flash**: 2MB
- **RAM**: 264KB
- **オンボードLED**: GPIO25

## デバッグ（将来対応）

デバッグプローブ（Raspberry Pi Debug Probe または Picoprobe）入手後に対応予定。

```bash
# OpenOCD でデバッグサーバー起動
openocd -f interface/cmsis-dap.cfg -f target/rp2040.cfg

# GDB 接続
gdb-multiarch build/led_blink.elf -ex "target remote localhost:3333"
```
