# 2026-11-18 — G533QS 内置 ESP 与自动启动验证

**平台**：ASUS ROG G533QS；Ryzen 7 5800H；GeForce RTX 3080 Laptop 16 GB / GA104M（`10de:249c`，Subsystem `1043:1602`）；NVIDIA 驱动 621.01；PyTorch 2.8.0+cu128。仅此一台设备验证，非同环境重新测试未解锁基线。

## 真实启动记录

1. 15:01 左右：拔掉原 USB，从系统盘独立 EFI 启动项运行，保留 `DEBUG.ON`，按 U 确认。日志表明 `PATCH_PREFLIGHT status=0`、`MANUAL_U confirmed`、`PATCH_TRANSACTION result=0 ... FLR=1 safe=1`、`PATCH_STATE ... SS0=88888888 SS1=00000006 PLM=ffffffff matched=1`、`FULL_FINAL status=0 touched=1 restored=1`、`WINDOWS_START_INTENT ... reboot=0`。Windows 正常启动，GPU 驱动工作。
2. 15:12 左右：移除内置 EFI 的 `DEBUG.ON`，将独立启动项放在固件引导顺序首位；保留原 Windows Boot Manager。
3. 15:25 左右：无 USB、无人按 U 直接重启进入 Windows。驱动识别正常，PyTorch 计算仍达到解锁时的水平。EFI 审计显示 `DEBUG.ON=False`、`RunCount=1`（仅初次 RUN00）、`LogBytes=24650`、可用空间 80.36 MiB。

## Windows 性能（8192³ GEMM，20 次中位数）

| 精度 | 原 USB/手动验证后 | 内置 ESP 手动启动 | 内置 ESP 自动重启 |
|---|---:|---:|---:|
| FP32 | 14.82 | 14.72 | 14.77 TFLOPS |
| TF32 | 22.74 | 22.74 | 22.78 TFLOPS |
| FP16 | 74.65 | 74.40 | **74.79 TFLOPS** |
| BF16 | 73.03 | 74.14 | **74.00 TFLOPS** |

本记录只证明两轮 Windows 中的计算收益与原先 USB 解锁表现一致；不能推出性能倍增适用于全部 AI 工作流。原项目保存的未解锁基线（FP16 45.32、BF16 45.20 TFLOPS）与这些测试存在环境变量差异，**不是同环境严格 A/B**。

## 可复现构建哈希

- `bun run build`（手动版）：`B2ACC47CF4BD9CA7F5226D0F41003CAC272A03EC0FBA7B800BA21FEE48849911`。
- `bun run build:internal-auto`（自动版）：`16B128E5785E06AE254AEB129589C645366AD71131A684D0D1FAF079C5C34606`。

这两个输出由同一份源码和本机 LLVM 工具链重新构建，校验值与上述实机使用的相应二进制一致；公开仓库仅包含源码和非敏感的验收摘要，**不公开** `PROFILE.BIN`、原始 PROM、固件资产或原始运行日志。模拟测试、编译检查不替代新增自动分支的多机器硬件验证。

## 未完成测试

多台机器兼容性、长期冷启动重复性、睡眠/休眠后保持、驱动更新、BIOS 升级及实际应用端到端收益；失败预检仍需原 Windows Boot Manager 作为人工回退入口。
