# pico-deps

Raspberry Pi Pico開発用の依存関係を管理するディレクトリ。

## セットアップ

```bash
./setup.sh
```

## 含まれるもの

| ディレクトリ | 説明 |
|-------------|------|
| pico-sdk/ | Raspberry Pi Pico公式SDK |
| FreeRTOS-Kernel/ | FreeRTOS カーネル（SMP対応） |

## 注意

- このディレクトリはgit管理外（.gitignoreで除外）
- 各依存関係は個別のgitリポジトリとしてcloneされる
