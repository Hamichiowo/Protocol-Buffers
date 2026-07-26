# Protocol Buffers Compatibility Toolkit

這個專案提供一個輕量、可重複執行的 Protocol Buffers `protoc` 相容性檢查流程。它會比較兩個指定版本的 `protoc` 對同一組 schema probe 的處理結果，方便在升級工具鏈前確認行為是否符合預期。

## 內容

```text
.
├── docker/
│   ├── baseline/Dockerfile     # baseline protoc 環境
│   └── current/Dockerfile      # current protoc 環境
├── docs/compatibility-notes.md # 相容性檢查說明
├── scripts/check-protoc-compatibility.sh
├── scripts/check-secrets.sh
├── .gitignore
└── Makefile
```

## 本機執行

需要 `bash`、`curl`、`unzip`、`python3`。

```bash
make verify
```

腳本會從官方 GitHub release 下載指定版本的 `protoc` 到暫存目錄，產生臨時 schema probe，並比較 baseline / current 的輸出。測試資料只會在暫存目錄中產生，預設會在結束後刪除。

## Docker 執行

需要 Docker。

```bash
make docker-baseline
make docker-current
```

若只想建置映像檔：

```bash
make build
```

## 專案檢查

```bash
make check
```

`make check` 會執行 shell 語法檢查、Markdown surface audit，以及簡單的 secret-like 字串掃描。

## 清理

```bash
make clean
```

## 注意事項

不要把個人 credential、公司資料、真實 schema 或本機設定檔放入此專案。這個工具只需要臨時產生的測試資料即可完成相容性檢查。
