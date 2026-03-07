# Embassy (Rust) 開発環境

作成日: 2026-02-24
更新日: 2026-03-07
目的: Raspberry Pi Pico 2 (RP2350) 向け USB HIDデバイスをRust/Embassyで開発する

---

## 1. 概要

Embassy は Rust の `async/await` をベースにした組み込みフレームワーク。
`embassy-rp` + `embassy-usb` を使い、USBスタックを非同期で扱う。
C/FreeRTOS環境（`pico-freertos/`）と独立して共存する。

**対象ボード**: Raspberry Pi Pico 2（RP2350、Cortex-M33、4MB Flash、520KB RAM）
**Rustターゲット**: `thumbv8m.main-none-eabihf`

> Pico（RP2040）への切り替え方法は各ファイルのコメントを参照。

---

## 2. ディレクトリ構成

```
rpi_pico/
├── docs/
│   └── embassy-dev-plan.md     # このファイル
├── pico-freertos/              # C/FreeRTOS環境（既存・変更なし）
└── pico-embassy/               # Embassy/Rust環境
    ├── Dockerfile
    ├── docker-compose.yml
    └── projects/
        ├── led-blink/          # Phase 1: Lチカ（動作確認済み）
        └── usb-hid-mouse/      # Phase 2: USB HIDマウス（予定）
```

各プロジェクトの構成:

```
led-blink/
├── Cargo.toml
├── .cargo/config.toml
├── build.rs
├── memory.x
└── src/main.rs
```

---

## 2. 書き込み方法

### 方法A: BOOTSEL + UF2（追加HW不要）

BOOTSELボタンを押しながらUSB接続 → `RPI-RP2` ドライブに `.uf2` をコピー。
デバッグログ不可。

### 方法B: Picoprobe + SWD（推奨）

別途 Pico 1台を Picoprobe として使用。`cargo run` 一発で書き込み＆defmt RTTログ出力。

```
[PC] --USB--> [Pico（Picoprobeファーム）] --SWD--> [Pico 2（開発対象）]
```

#### Picoprobeのセットアップ（初回のみ）

1. Picoprobeファームウェアをダウンロード（`debugprobe.uf2`）
   - https://github.com/raspberrypi/debugprobe/releases
2. Picoprobe用Picoに書き込み（BOOTSEL接続 → UF2コピー）
3. SWD配線:

| Picoprobe側 | Pico 2側（DEBUGコネクタ） |
|------------|--------------------------|
| GP2 (SWDCLK) | SWDCLK |
| GP3 (SWDIO) | SWDIO |
| GND | GND |

#### probe-rs udevルール設定（ホスト側・初回のみ・sudo必要）

```bash
curl -fsSL https://probe.rs/files/69-probe-rs.rules | sudo tee /etc/udev/rules.d/69-probe-rs.rules
sudo udevadm control --reload-rules && sudo udevadm trigger
sudo usermod -aG plugdev $USER
# ログアウト・ログインしてグループを反映
```

---

## 3. Docker環境

### Dockerfile

```dockerfile
FROM rust:1-slim-bookworm

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y \
    build-essential pkg-config libusb-1.0-0-dev libudev-dev git \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

# Pico 2 (RP2350, Cortex-M33)
RUN rustup target add thumbv8m.main-none-eabihf
# Pico (RP2040, Cortex-M0+): uncomment if targeting Pico
# RUN rustup target add thumbv6m-none-eabi

RUN cargo install flip-link
RUN cargo install elf2uf2-rs
# NOTE: probe-rs-tools のビルドには約30分かかる
RUN cargo install probe-rs-tools

WORKDIR /projects
```

### docker-compose.yml

```yaml
services:
  pico-embassy:
    build:
      context: .
      dockerfile: Dockerfile
    container_name: pico_embassy_container
    user: "${UID:-1000}:${GID:-1000}"
    environment:
      - TZ=Asia/Tokyo
      - HOME=/tmp
    volumes:
      - ./projects:/projects
      - /dev/bus/usb:/dev/bus/usb
      - /sys:/sys:ro
      - ${HOME}/.cargo/registry:/usr/local/cargo/registry
    privileged: true
    tty: true
    stdin_open: true
```

**注意**: `${HOME}/.cargo/registry` をバインドマウントすることで、ホストのCargoキャッシュを共有する（named volumeはパーミッション問題が発生するため使用しない）。

---

## 4. プロジェクト設定ファイル

### Cargo.toml

```toml
[package]
name = "led-blink"
version = "0.1.0"
edition = "2021"

[dependencies]
# crates.io 0.2.x は RP2350 非対応のため git 依存を使用
# 全 embassy-* を同一ソース（git）で揃えることでバージョン競合を回避
embassy-executor = { git = "https://github.com/embassy-rs/embassy", features = ["arch-cortex-m", "executor-thread"] }
# Pico 2 (RP2350): "rp235xa" feature が必須
embassy-rp       = { git = "https://github.com/embassy-rs/embassy", features = ["defmt", "time-driver", "rp235xa", "critical-section-impl", "rt"] }
# Pico (RP2040): 上の行を下記に置き換える
# embassy-rp    = { git = "https://github.com/embassy-rs/embassy", features = ["defmt", "time-driver", "critical-section-impl", "rt"] }
embassy-time     = { git = "https://github.com/embassy-rs/embassy", features = ["defmt"] }

defmt       = "0.3"
defmt-rtt   = "0.4"
panic-probe = { version = "0.3", features = ["print-defmt"] }
cortex-m    = { version = "0.7", features = ["inline-asm"] }
cortex-m-rt = "0.7"

[profile.release]
opt-level = "s"
debug     = 2

[profile.dev]
opt-level = "s"
debug     = 2
```

### .cargo/config.toml

```toml
# Pico 2 (RP2350, Cortex-M33)
[build]
target = "thumbv8m.main-none-eabihf"

# Pico (RP2040): 上をコメントアウトして下を有効化
# [build]
# target = "thumbv6m-none-eabi"

[target.'cfg(all(target_arch = "arm", target_os = "none"))']
runner = "probe-rs run --chip RP235x"
# Pico (RP2040): runner = "probe-rs run --chip RP2040"

# リンカフラグは build.rs で設定（cargo:rustc-link-arg-bins）

[env]
DEFMT_LOG = "debug"
```

### memory.x（RP2350）

```
MEMORY {
    FLASH : ORIGIN = 0x10000000, LENGTH = 4096K
    RAM   : ORIGIN = 0x20000000, LENGTH = 520K
}

SECTIONS {
    /* IMAGE_DEF (.start_block) はフラッシュ先頭4KB以内であればよい。
     * .vector_table の直後に配置する。 */
    .start_block : ALIGN(4)
    {
        __start_block_addr = .;
        KEEP(*(.start_block));
        KEEP(*(.boot_info));
    } > FLASH
} INSERT AFTER .vector_table;

_stext = ADDR(.start_block) + SIZEOF(.start_block);
```

> **RP2040との違い**: RP2040は BOOT2 を `0x10000000` に置くが、RP2350は `.vector_table` を先頭に置き、IMAGE_DEF はその直後でよい。

### build.rs

```rust
use std::env;
use std::fs::File;
use std::io::Write;
use std::path::PathBuf;

fn main() {
    let out = &PathBuf::from(env::var_os("OUT_DIR").unwrap());
    File::create(out.join("memory.x"))
        .unwrap()
        .write_all(include_bytes!("memory.x"))
        .unwrap();
    println!("cargo:rustc-link-search={}", out.display());
    println!("cargo:rerun-if-changed=memory.x");

    println!("cargo:rustc-link-arg-bins=--nmagic");
    println!("cargo:rustc-link-arg-bins=-Tlink.x");
    println!("cargo:rustc-link-arg-bins=-Tdefmt.x");
}
```

---

## 5. 開発ワークフロー

### 5.1 初回セットアップ

```bash
# Dockerイメージのビルド（probe-rsのビルドで約30分）
cd pico-embassy
docker compose build
```

### 5.2 コンテナ起動

```bash
cd pico-embassy
docker compose run --rm pico-embassy bash
```

USB権限でエラーが出る場合はrootで起動:

```bash
docker compose run --rm --user root pico-embassy bash
```

### 5.3 ビルド＆書き込み（Picoprobe使用・方法B）

```bash
# コンテナ内
cd /projects/led-blink
cargo run
# → ビルド → Picoprobe経由でPico 2に書き込み → defmt RTTログをストリーム表示
```

### 5.4 UF2書き込み（方法A）

```bash
# コンテナ内
cd /projects/led-blink
cargo build --release
elf2uf2-rs target/thumbv8m.main-none-eabihf/release/led-blink led-blink.uf2

# ホスト側: BOOTSELボタンを押しながらUSB接続後
cp led-blink.uf2 /media/$USER/RPI-RP2/
```

---

## 6. 実装フェーズ

| フェーズ | 内容 | 状態 |
|---------|------|------|
| **Phase 1** | Docker環境構築・Lチカ動作確認 | **完了** |
| **Phase 2** | USB HIDマウス実装 | 未着手 |
| **Phase 3** | USB HIDキーボード実装 | 未着手 |
| **Phase 4** | 複合HIDデバイス（マウス+キーボード） | 未着手 |

---

## 7. pico-freertos との共存

| | pico-freertos | pico-embassy |
|--|--|--|
| 言語 | C/C++ | Rust |
| フレームワーク | FreeRTOS | Embassy |
| ビルド | CMake + make | Cargo |
| 依存管理 | pico-deps/ (git clone) | Cargo.toml (git依存) |
| 書き込み | UF2 / picotool | UF2 / probe-rs |
