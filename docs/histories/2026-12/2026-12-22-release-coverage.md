## 2026-12-22 | 任务：移除 Pop Release 依赖中的覆盖率插桩

- **Links:** None
- **Context:** `Codex / GPT-6 / macOS 27.3 / Xcode 27.3`

### 目标

避免发布包携带测试覆盖率数据，建立双架构体积基线。

### 关键决策与变更

- 在本机 Xcode 上，测试计划省略 `codeCoverage` 时，普通 Release build 的构建请求带有 `CLANG_COVERAGE_MAPPING = YES`。主 target 的 `ENABLE_CODE_COVERAGE = NO` 已生效，但未覆盖独立构建的 Swift Package target。
- 两个测试计划都显式关闭默认覆盖率。需要采集时给测试命令传 `-enableCodeCoverage YES`，避免依赖本机默认值。
- 仅在分析时传 `LD_GENERATE_MAP_FILE=YES`。按模块汇总两个 Link Map 的存活符号，排除零填充区和已剔除符号。共享依赖单列，符号大小不等同于移除依赖的净收益。

### 验证

| 无签名 Release（十进制 MB） | 修复前 | 修复后 |
| --- | ---: | ---: |
| 双架构主程序 | 114.47 | 76.00 |
| 双架构 App（统一资源） | 128.66 | 90.20 |
| arm64 App（统一资源） | 71.66 | 51.23 |

- 使用 generic macOS 目标，按普通文件字节数求和。基线构建缓存多出旧图标 42,426 字节，表中扣除。单架构用 `ditto --arch arm64` 提取。
- 通过 `size -m -arch` 分别核查两种架构，原有 30.56 MB 的覆盖率与计数器段消失。主程序共减少 38.47 MB。
- 双架构 Link Map 中，Vapor 依赖链独占 28.65 MB，OpenAI 依赖链独占 8.94 MB，SFSafeSymbols 占 3.38 MB。Vapor 与 AsyncAlgorithms 共用的 swift-collections 另占 2.22 MB。
- Debug 定向测试 5 项通过，项目警告为零。显式开启覆盖率后，首次 xccov 报告无源文件，使用 `EASYDICT_AGENT_DISABLE_CAS=1` 重跑可见源文件与命中行。
