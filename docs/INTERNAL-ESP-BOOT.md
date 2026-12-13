# 内置 EFI 分区自动解锁（ROG G533QS 实机验证）

> 实验性高级选项。默认 USB 包继续采用按 U 手动确认。该方案在一台 ASUS ROG Strix G533QS / Ryzen 7 5800H / RTX 3080 Laptop 16 GB（PCI `10de:249c`、Subsystem `1043:1602`）上完成测试；不保证其他主板、固件、驱动或机器兼容。不是永久修改显卡：每次真正断电后仍需重新执行易失寄存器解锁。

## 两套独立构建

| 命令 | 输出 | 行为 |
|---|---|---|
| `bun run build` | `build/efi/BOOTX64.EFI` | 原 v22 USB/手动版；始终要求按 U |
| `bun run build:internal-auto` | `build/efi-internal-auto/BOOTX64.EFI` | **显式选择**的自动版；内置 ESP + 无 `DEBUG.ON` + 本机配置未变化时，5 秒倒计时后执行 |

均需 Bun、LLVM clang 与 lld-link。可使用 `LLVM_BIN` 指定工具目录。两套输出互不覆盖；发布仓库不提供 NVIDIA 固件、PROM、机器配置或编译好的 EFI 文件。**不要把自动版当作普通 USB 包提供给他人**：当前自动确认逻辑由编译选项和 `DEBUG.ON` 状态控制，不会检测是否真的从内置磁盘启动。

自动版在预检通过并且没有检测到 PROFILE/PROM 变化后才倒计时。倒计时内任意按键取消；当 `DEBUG.ON` 存在或 PROFILE 更新需要确认时，必须按 U。即使中止或预检失败，本版可能停止在固件界面，不保证自动转入正常 Windows；应从固件启动菜单选原 Windows Boot Manager 恢复。自动倒计时不是无风险、无人工介入的故障恢复。

## 安装在什么地方

**不是直接把 EFI 放进 `C:\`（NTFS）根目录。** 应安装到**承载 C 盘 Windows 的那块物理硬盘**上的 FAT32 EFI System Partition（ESP）。在 G533QS 实测，系统盘是 GPT，ESP 标称 200 MiB（实际约 196 MiB），安装前可用约 161 MiB，部署约 84.5 MB 后剩余约 80.36 MiB。其他机器的 ESP 可能只有 100 MiB：空间不足则停止，不强行填满或缩分区。

目录结构（仅展示名字；下面的私有数据**不得提交 GitHub**）：

```text
ESP:/
  EFI/
    Microsoft/Boot/bootmgfw.efi   # Windows 原文件：绝不覆盖
    NVUNLOCK/BOOTX64.EFI           # build:internal-auto 的产物
  RTX-UNLOCK/
    ASSETS/                        # 本机生成并校验的 5 个 NVIDIA 固件文件
    PROFILE.BIN                    # 本机专用配置，禁止跨机器复用或公开
    DEBUG.ON                       # 初次手动试机必须存在；验收后移除
    RUN00/                         # 初次试机日志，供验证
```

## 建议操作顺序（高级用户）

1. **检查与备份**：确认系统支持 UEFI/GPT，独显标识、独立显示路径和固件符合要求，Secure Boot 已关闭；核对 BitLocker/设备加密是否开启，保存恢复密钥。先备份原 ESP 和 BCD，并记录原固件引导顺序。保证复制全部文件之后，ESP 仍有足够空间（建议至少 64 MiB 余量）。不要改写 `EFI/Microsoft`、`EFI/Boot` 的原文件。
2. **准备资产**：按原 README 的官方来源下载并校验 5 个固件。本机 `PROFILE.BIN` 由本机探测生成，切勿拷贝他人的。安装自动构建的 EFI 到 `EFI/NVUNLOCK/BOOTX64.EFI`；`RTX-UNLOCK` 位于**同一个 ESP** 的根目录。开始测试时保留空文件 `DEBUG.ON`。
3. **创建测试启动项**：为 `\\EFI\\NVUNLOCK\\BOOTX64.EFI` 建一个独立 UEFI 启动项，**先放在 Windows Boot Manager 后面**，不要覆盖 Windows 引导路径，也不要先设为首位。Windows 的 `bcdedit /copy {bootmgr}` 可建立独立项，之后需核对 `device` 指向同一个 ESP、`path` 精确且能在固件菜单选择；不同设备的 ESP、权限、BootOrder 行为不同，不提供通用一键改 BCD 脚本。
4. **先手动测试**：从 BIOS/UEFI 一次性启动菜单选择测试项；`DEBUG.ON` 存在时，预检通过后按 U。观察一次 FLR、`SS0=88888888`、SS1 保持当前初始值、`matched=1`、`safe=1` 和 Windows 同次启动成功。进 Windows 后跑 `python benchmarks/gemm_bench.py 8192` 验证实际算力，并备份 `RUNxx` 日志。
5. **再启用免操作**：首次手动启动与 Windows 算力均通过后，**仅从内置 ESP** 删除 `RTX-UNLOCK/DEBUG.ON`，将新的独立 UEFI 启动项调到 Windows Boot Manager 前面。下一次冷启动/热重启不按 U，验证 Windows 正常进入及 FP16/BF16 收益；保留原 Windows Boot Manager 作为回退项。
6. **恢复**：若自动启动卡在预检或恢复不确定，关闭机器后通过固件启动菜单选择原 Windows Boot Manager。需要彻底撤销时，先恢复原固件 BootOrder，再删除新增的解锁启动项和 `EFI/NVUNLOCK`、`RTX-UNLOCK`，**不要删除 `EFI/Microsoft`**；利用备份核对原 ESP 和 BCD。

## 日志容量与静默模式

- 有 `RTX-UNLOCK/DEBUG.ON`：逐次记录在 `RUN00` 至 `RUN99`，最多 100 个调试槽位；持续使用可能耗尽槽位或 ESP 空间，需人工归档并检查。
- 无 `DEBUG.ON`：`Quiet` 静默模式不创建新的 `RUNxx` 日志，已有 RUN 不会自动删除。故障时应改为手动调试模式收集新日志，而非在没有证据时不断重复自动尝试。
- 实测一次启用自动模式后的重启：`DEBUG.ON=False`、`RunCount=1`（仅旧 RUN00）、日志总量 24,650 bytes、ESP 剩余 80.36 MiB。请不要将这个空间数值视为其他机器的保证。

## 已确认的实测边界

2026-11-18，同一台 G533QS 完成（1）内置 ESP/DEBUG.ON 手动按 U 解锁并交棒 Windows；（2）无 U 盘、去除 DEBUG.ON 的一次自动重启；两次均能在 Windows 运行 CUDA 与 PyTorch 8192 GEMM。详细数据见 [实测记录](validation/internal-esp-2026-11-18.md)。

真实断电后的长期保持、休眠唤醒、不同 GPU 版本及其他主板未验证；驱动加载后掉锁仍可能发生。**EFI 成功读回不等于运行中永远保持解锁**，运行性能及必要时的系统内读回才是后续判据。

## English note

An **opt-in** internal ESP build exists alongside the unchanged default manual USB build. First validate with `DEBUG.ON` and a physical U confirmation; only after verified same-boot Windows handoff should `DEBUG.ON` be removed for the five-second unattended countdown. Preserve the original Windows Boot Manager as a recovery option. This is a volatile per-boot unlock, not a persistent VBIOS or fuse change. No hardware-specific profiles or NVIDIA assets are distributed.
