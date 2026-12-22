## 2026-12-22 | 任务：独立 Pop 的本机签名身份

- **Links:** None
- **Context:** Codex / GPT-6 / macOS 27.3 / Xcode 27.3

### 目标

让本机 Pop 在更新后仍能匹配自己的录屏授权。

### 关键决策与变更

- 原安装包采用临时签名，沿用 Easydict 标识。系统日志显示原开发者证书要求不匹配，录屏检查返回 Unknown。
- Release 使用 `local.umi.Pop` 和登录钥匙串中的 `Pop Local Code Signing` 自签名代码签名身份。Debug 保持独立。
- URL 类型名称跟随构建标识，保留原 URL scheme 以兼容已有调用。
- 本地构建不要追加 `CODE_SIGN_IDENTITY=-`。其他机器需自行配置代码签名身份，证书和私钥不入库。

### 验证

- 使用 `codesign -d -r-` 比较不同产物，应同时包含相同的 identifier 和 certificate leaf 指纹。
- 使用 `codesign --verify --deep --strict` 核验包完整性。

### 后续

- 首次切换或证书更换后需要重新授权。仅复用证书名称不能保持同一签名身份。
- 自签证书仅供本机使用，外部分发需另行配置 Developer ID 与公证。
