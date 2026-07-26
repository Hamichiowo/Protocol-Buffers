# Protocol Buffers CVE-2021-22570 Lab

這個倉庫是 Protocol Buffers `protoc` 編譯器漏洞 CVE-2021-22570 的安全研究環境。內容只示範本機編譯器在處理含 NUL 字元的 `.proto` 名稱、package 或 symbol 時，受影響版本可能發生空指標 dereference / crash；不包含遠端服務、payload 產生器或任何可用於攻擊的自動化鏈。

## CVE 摘要

- CVE: `CVE-2021-22570`
- 元件: Google Protocol Buffers `protoc`
- 類型: `CWE-476` Null Pointer Dereference
- 受影響版本: Protocol Buffers `< 3.15.0`
- 修補版本: Protocol Buffers `>= 3.15.0`
- 影響: 在不安全地把外部資料轉成 `.proto` schema 或 descriptor 的工作流程中，可能造成本機 compiler crash / denial of service。

重點：這不是一般 protobuf runtime message parsing 的 RCE。上游修補重點是避免 NUL char 的 symbol、package、file name 造成 crash。

## 倉庫內容

```text
.
├── docker/
│   ├── vulnerable/Dockerfile   # protoc 3.14.0 驗證環境
│   └── fixed/Dockerfile        # protoc 3.15.0 對照環境
├── docs/references.md          # 參考資料與安全邊界
├── scripts/verify-cve-2021-22570.sh
├── .gitignore
└── Makefile
```

## 快速驗證

### 本機驗證

需要 `bash`、`curl`、`unzip`、`python3`。

```bash
./scripts/verify-cve-2021-22570.sh
```

腳本會下載官方 GitHub release 的 `protoc` 3.14.0 與 3.15.0 到暫存目錄，產生臨時 NUL 測試 schema，並比較 vulnerable / fixed 的行為。此安全 probe 在官方二進位上可能只得到 parser rejection；腳本仍會確認 3.14.0 是受影響版本範圍、3.15.0 是修補版本，避免把未重現的 crash 誇大成 exploit。所有測試資料都在暫存目錄內產生，結束後刪除。

### Docker 驗證

需要 Docker。

```bash
make docker-vulnerable
make docker-fixed
```

若只想建置環境：

```bash
make build
```

## 敏感內容保護

這個 repo 從空白遠端倉庫建立，只提交 allowlisted 的 lab 檔案。`.gitignore` 排除暫存、下載、credential、環境設定與本機產物。提交前請執行：

```bash
make check-secrets
```

## 安全使用聲明

請只在本機、隔離或授權的研究環境執行。不要把個人 credential、公司資料、真實 schema 或敏感 payload 放入此倉庫。
