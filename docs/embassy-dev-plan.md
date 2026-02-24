# Embassy (Rust) 開発環境 計画書

作成日: 2026-02-24
目的: Raspberry Pi Pico (RP2040) 向け USB HIDデバイスをRust/Embassyで開発する

---

## 1. 概要

Embassy は Rust の `async/await` をベースにした組み込みフレームワーク。
RP2040向けの `embassy-rp` + `embassy-usb` を使い、USBスタックを非同期で扱う。
C/FreeRTOS環境（`pico-freertos/`）と独立して共存させる。

---

## 2. 目標ディレクトリ構成

```
rpi_pico/
├── CLAUDE.md
├── docs/
│   └── embassy-dev-plan.md     # このファイル
├── pico-deps/                  # C/FreeRTOS用依存関係（既存・変更なし）
├── pico-freertos/              # C/FreeRTOS環境（既存・変更なし）
└── pico-embassy/               # Embassy/Rust環境（新規）
    ├── Dockerfile
    ├── docker-compose.yml
    └── projects/
        └── usb-hid-mouse/      # 最初のサンプルプロジェクト
            ├── Cargo.toml
            ├── .cargo/
            │   └── config.toml
            ├── build.rs
            ├── memory.x
            └── src/
                └── main.rs
```

---

## 3. 書き込み方法の選択肢

2種類の書き込み方法を両対応する設計にする。

### 方法A: BOOTSEL + UF2（ドラッグ＆ドロップ）

- 追加ハードウェア不要
- BOOTSELボタンを押しながらUSB接続 → `RPI-RP2` ドライブに `.uf2` をコピー
- デバッグ不可（printf デバッグのみ）
- ツール: `elf2uf2-rs`

```
[PC] --USB--> [Pico（BOOTSELモード）]
              UF2書き込み後、自動リブート
```

### 方法B: Picoprobe + SWD（probe-rs）★推奨

- 別途 Pico 1台を Picoprobe として使用
- BOOTSELボタン操作不要（ワンコマンド書き込み）
- `defmt` + RTT によるログ出力・デバッグが可能
- ツール: `probe-rs`

```
[PC] --USB--> [Pico（Picoprobeファーム）] --SWD--> [Pico（開発対象）]
```

#### Picoprobeのセットアップ（ホスト側・事前に1回）

1. Picoprobeファームウェアをダウンロード
   - https://github.com/raspberrypi/picoprobe/releases
2. Picoprobe用Picoを BOOTSEL接続 → `picoprobe.uf2` を書き込み
3. SWD配線（3本）:

| Picoprobe側 | 開発対象Pico側 |
|------------|--------------|
| GP2 (SWDIO) | SWDIO |
| GP3 (SWDCLK) | SWDCLK |
| GND | GND |

#### udevルール設定（ホスト側・sudo必要）

コンテナからUSBデバイスにアクセスするためにudevルールを追加：

```bash
# ホスト側で実行（sudo必要）
sudo tee /etc/udev/rules.d/99-picoprobe.rules << 'EOF'
# Raspberry Pi Picoprobe (CMSIS-DAP v2)
SUBSYSTEM=="usb", ATTRS{idVendor}=="2e8a", ATTRS{idProduct}=="000c", MODE="0666", GROUP="plugdev"
# Raspberry Pi Debug Probe
SUBSYSTEM=="usb", ATTRS{idVendor}=="2e8a", ATTRS{idProduct}=="0004", MODE="0666", GROUP="plugdev"
EOF
sudo udevadm control --reload-rules && sudo udevadm trigger
```

---

## 4. Dockerコンテナ設計

### 4.1 ベースイメージ

`rust:1-slim-bookworm` を採用。理由：
- 公式Rustイメージで rustup/cargo が整備済み
- Debian系なのでパッケージ管理が容易
- slim でイメージサイズを抑える

### 4.2 Dockerfile

```dockerfile
FROM rust:1-slim-bookworm

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y \
    build-essential \
    pkg-config \
    libusb-1.0-0-dev \
    libudev-dev \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

# クロスコンパイルターゲット（Cortex-M0+）
RUN rustup target add thumbv6m-none-eabi

# elf2uf2変換ツール（方法A: BOOTSEL書き込み用）
RUN cargo install elf2uf2-rs

# flip-link（スタックオーバーフロー検出リンカ）
RUN cargo install flip-link

# probe-rs（方法B: Picoprobe書き込み・デバッグ用）
RUN cargo install probe-rs-tools

WORKDIR /projects
```

### 4.3 docker-compose.yml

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
      - /dev/bus/usb:/dev/bus/usb      # USBデバイスアクセス
      - cargo-cache:/usr/local/cargo/registry  # Cargoキャッシュ永続化
    privileged: true                   # Picoprobe USB アクセスに必要
    tty: true
    stdin_open: true

volumes:
  cargo-cache:
```

> **補足**: `privileged: true` はPicoprobeのUSBアクセスに必要。
> セキュリティを重視する場合は `devices:` で特定デバイスのみ許可する方式も検討。

---

## 5. プロジェクト構成（Cargo）

### 5.1 Cargo.toml（主要依存関係）

```toml
[package]
name = "usb-hid-mouse"
version = "0.1.0"
edition = "2021"

[dependencies]
# Embassy コア
embassy-executor = { version = "0.6", features = ["arch-cortex-m", "executor-thread"] }
embassy-rp       = { version = "0.2", features = ["defmt", "unstable-pac", "time-driver"] }
embassy-time     = { version = "0.3", features = ["defmt"] }
embassy-usb      = { version = "0.3", features = ["defmt"] }

# USB HID
usbd-hid = { version = "0.7", features = ["defmt"] }

# ロギング（defmt + RTT でPicoprobe経由出力）
defmt     = "0.3"
defmt-rtt = "0.4"

# パニックハンドラ
panic-probe = { version = "0.3", features = ["print-defmt"] }

# low-level
cortex-m    = { version = "0.7", features = ["inline-asm"] }
cortex-m-rt = "0.7"

[profile.release]
debug     = 2       # probe-rs デバッグに必要
opt-level = "s"     # サイズ優先最適化
```

### 5.2 .cargo/config.toml

```toml
[build]
target = "thumbv6m-none-eabi"

[target.thumbv6m-none-eabi]
# 方法B使用時: cargo run で直接Picoprobe経由書き込み
runner = "probe-rs run --chip RP2040"
rustflags = [
    "-C", "link-arg=--nmagic",
    "-C", "link-arg=-Tlink.x",
    "-C", "link-arg=-Tdefmt.x",
    "-C", "linker=flip-link",   # スタックオーバーフロー検出
]
```

### 5.3 memory.x（RP2040メモリマップ）

```
MEMORY {
    BOOT2 : ORIGIN = 0x10000000, LENGTH = 0x100
    FLASH : ORIGIN = 0x10000100, LENGTH = 2048K - 0x100
    RAM   : ORIGIN = 0x20000000, LENGTH = 256K
}
```

---

## 6. 開発ワークフロー

### コンテナ起動

```bash
cd pico-embassy
docker compose run --rm pico-embassy bash
```

### ビルド（コンテナ内・共通）

```bash
cd /projects/usb-hid-mouse
cargo build --release
# → target/thumbv6m-none-eabi/release/usb-hid-mouse (ELF)
```

### 書き込み（方法A: BOOTSEL + UF2）

```bash
# コンテナ内: ELF → UF2 変換
elf2uf2-rs \
  target/thumbv6m-none-eabi/release/usb-hid-mouse \
  usb-hid-mouse.uf2

# ホスト側: BOOTSELボタンを押しながらUSB接続後
cp usb-hid-mouse.uf2 /media/$USER/RPI-RP2/
```

### 書き込み（方法B: Picoprobe）

```bash
# コンテナ内: ビルド＆書き込み一発
cargo run --release

# または明示的に probe-rs で書き込み
probe-rs download --chip RP2040 \
  target/thumbv6m-none-eabi/release/usb-hid-mouse
```

### ログ確認（方法B・Picoprobe使用時のみ）

```bash
# コンテナ内: defmt RTT ログをリアルタイム表示
probe-rs attach --chip RP2040 \
  target/thumbv6m-none-eabi/release/usb-hid-mouse
```

---

## 7. USB HIDマウスのサンプル実装概要

```rust
// Embassy の async タスクでUSBとHIDを分離
#[embassy_executor::task]
async fn usb_task(mut usb: UsbDevice<'static, Driver<'static, USB>>) {
    usb.run().await;
}

#[embassy_executor::task]
async fn hid_task(hid: HidReaderWriter<'static, Driver<'static, USB>, 1, 8>) {
    loop {
        let report = MouseReport { buttons: 0, x: 10, y: 0, wheel: 0 };
        hid.write_serialize(&report).await.ok();
        Timer::after_millis(10).await;
    }
}
```

---

## 8. 実装フェーズ

| フェーズ | 内容 | 成果物 |
|---------|------|--------|
| **Phase 1** | Docker環境構築・Lチカ動作確認 | Dockerfile, docker-compose.yml, `led-blink` |
| **Phase 2** | USB HIDマウス実装 | `usb-hid-mouse` |
| **Phase 3** | USB HIDキーボード実装 | `usb-hid-keyboard` |
| **Phase 4** | 複合HIDデバイス（マウス+キーボード） | `usb-hid-composite` |

---

## 9. 未決事項・リスク

| 項目 | 内容 |
|------|------|
| Embassyバージョン | API変化が激しい。バージョンを固定管理する必要あり |
| probe-rs USB権限 | `privileged: true` またはudevルール設定が必要 |
| Cargoビルド初回時間 | 依存クレートが多く5〜15分かかる可能性。キャッシュ必須 |
| Picoprobe入手状況 | 未入手の場合は方法Aのみで Phase 1〜2 は進められる |
| defmt ログ | Picoprobeなし環境ではログ確認不可（panic時も無音） |

---

## 10. pico-freertos との共存

両環境は完全に独立しており干渉しない：

| | pico-freertos | pico-embassy |
|--|--|--|
| 言語 | C/C++ | Rust |
| フレームワーク | FreeRTOS | Embassy |
| ビルド | CMake + make | Cargo |
| 依存管理 | pico-deps/ (git clone) | Cargo.toml (crates.io) |
| 書き込み | UF2 / picotool | UF2 / probe-rs |
