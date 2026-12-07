# EGO1 CPU 小组交接

本项目是运行在 EGO1 Type-C 板上的 32 位 MIPS 单周期 CPU。Vivado 版本为 **2024.2**，目标器件为 `xc7a35tcsg324-1`，板级顶层为 `ego1_top`。乘法器位于 DFX（动态功能交换）分区 `u_cpu/u_mul`。

## 克隆后打开工程

1. 从 GitHub 克隆后，保持 `board/` 和 `addr_4bit/` 同在仓库根目录。
2. 在 Vivado 2024.2 中选择 **Open Project**，打开 [board/ego1/build/ego1_cpu.xpr](board/ego1/build/ego1_cpu.xpr)。在 **Sources** 中可查看 `ego1_top` 及其下的 CPU。

[addr_4bit.xpr](addr_4bit/addr_4bit.xpr) 是早期 CPU 工程，仍引用本次交接范围外的波形配置。请直接打开板级 XPR 来保留现有 DFX 配置。若 XPR 缺失，[create_project.tcl](board/ego1/create_project.tcl) 的新建流程不会恢复 DFX 分区和两套配置。[build.tcl](board/ego1/build.tcl) 只构建主实现 `impl_1`。

## 改哪些文件

| 修改内容 | 文件 |
| --- | --- |
| CPU 数据通路、译码、访存 | [CPU RTL 目录](addr_4bit/addr_4bit.srcs/sources_1/new/)，从 [cpu_top.v](addr_4bit/addr_4bit.srcs/sources_1/new/cpu_top.v) 和 [controller.v](addr_4bit/addr_4bit.srcs/sources_1/new/controller.v) 入手 |
| 上板运行的指令 | [共享 program.mem](addr_4bit/addr_4bit.srcs/sources_1/new/program.mem)，改完后重新综合、实现并生成 bit 文件 |
| 板级时钟、单步、复位、LED 和引脚 | [ego1_top.v](board/ego1/ego1_top.v)、[button_debounce.v](board/ego1/button_debounce.v)、[ego1.xdc](board/ego1/ego1.xdc) |
| 乘法器和 DFX 占位模块 | [rm_mul 的 mul_slot.v](board/ego1/rm_mul/mul_slot.v) 实现乘法，[rm_empty 的 mul_slot.v](board/ego1/build/ego1_cpu.srcs/sources_1/new/mul_slot.v) 表示乘法器不可用 |

共享 ROM 当前依次执行 `addiu $1,$0,5`、`addiu $2,$0,3`、`mul $4,$1,$2`，随后在 `0x0C` 循环。乘法器可用且解除隔离时，`$4` 应写入 15。使用 `rm_empty` 时，CPU 到 `0x08` 会等待乘法器。

## 跑乘法仿真

用 Vivado 自带的 XSim 做行为仿真。先在仓库之外新建临时 RTL 工程，器件选 `xc7a35tcsg324-1`。

1. 在 **Design Sources** 中加入 [CPU RTL 目录](addr_4bit/addr_4bit.srcs/sources_1/new/)下的 `.v` 文件及 [rm_mul/mul_slot.v](board/ego1/rm_mul/mul_slot.v)，设计顶层设为 `cpu_top`。每次仿真只编译这一份 `mul_slot`。
2. 在 **Simulation Sources** 中加入 [tb_mul_writeback.v](board/ego1/tests/mul_writeback/tb_mul_writeback.v)、[tb_mul_wait.v](board/ego1/tests/mul_writeback/tb_mul_wait.v) 和同目录的[测试 program.mem](board/ego1/tests/mul_writeback/program.mem)。这次仿真只使用测试目录里的 ROM。
3. 在 Vivado 的 **Tcl Console** 执行以下命令。两个测试台都未连接 `mul_isolate`，所以先让仿真停在 0 ns，将该输入置 0 再运行。

   ```tcl
   set tb tb_mul_writeback
   set_property top $tb [get_filesets sim_1]
   set_property xsim.simulate.runtime 0ns [get_filesets sim_1]
   update_compile_order -fileset sim_1
   launch_simulation -simset sim_1 -mode behavioral
   add_force /$tb/dut/mul_isolate 0
   run all
   ```

   `tb_mul_writeback` 应输出 `PASS: MUL 5 x 3 -> reg4 = 15`。关闭仿真后，把第一行改为 `set tb tb_mul_wait` 并重跑，检查乘法器不可用时停在 `0x08`，恢复可用且执行使能有效后仅写回一次并前进到 `0x0C`。

[旧板级 README](board/ego1/README.md) 和 [tb_cpu_top](addr_4bit/addr_4bit.srcs/sim_1/new/tb_cpu_top.v) 的加法预期对应旧 ROM。[tb_all32](board/ego1/tests/tb_all32.v) 需要配套的指令测试程序。当前乘法改动以本节两项测试为准。

## 上板检查

在板级工程中依次为主实现 `impl_1`（`config_1 / rm_empty`）和子实现 `child_0_impl_1`（`config_2 / rm_mul`）生成 bit 文件。产物位于 `board/ego1/build/ego1_cpu.runs/` 下各自的运行目录。

只检查乘法结果时，用 **Hardware Manager → Program Device** 下载子实现目录中的完整 `ego1_top.bit`。若要验证动态切换，先下载主实现目录中的完整 `ego1_top.bit`，将 `SW4` 置 1 隔离乘法分区，再下载同一轮构建的子实现目录中的 `u_cpu_u_mul_rm_mul_partial.bit`，随后将 `SW4` 置 0 解除隔离。

确认 `SW0=0`（手动）、`SW2:SW1=01`（最近写回数据）、`SW3=0`（低 16 位）和 `SW4=0` 后，按 S1 复位，再用 S0 单步三次。乘法配置下，LED 应依次显示 `0x0005`、`0x0003`、`0x000F`。

## 两人怎么协作

首次上传的范围是 `board/`、`addr_4bit/` 和根目录 `README.md`。[板级 .gitignore](board/ego1/.gitignore) 忽略整个 `build/`，普通 `git add` 会跳过其中未跟踪的文件。请在仓库根目录额外强制暂存以下三个现有文件，分别是含 DFX 配置的工程、默认占位模块和综合设置引用的检查点。

```powershell
git add -f -- board/ego1/build/ego1_cpu.xpr board/ego1/build/ego1_cpu.srcs/sources_1/new/mul_slot.v board/ego1/build/ego1_cpu.srcs/utils_1/imports/synth_1/ego1_top.dcp
```

提交前用 `git diff --cached --name-only` 确认三项都在暂存区，并检查上传范围。其余 `.runs/`、`.sim/` 等生成目录可在本地重建。

两人分别从最新的 `main` 新建分支，例如 `feat/cpu` 和 `feat/board`。以下以第一位组员为例。

```powershell
git switch main
git pull --ff-only
git switch -c feat/cpu
```

完成改动并运行相关仿真后，暂存具体文件并提交，用 `git push -u origin HEAD` 推送自己的分支。在 GitHub 上向 `main` 发起 Pull Request，写明改了什么、运行了哪些测试及结果，请另一位组员审阅后再合并。若两人都要改 `cpu_top.v` 或共享 ROM，先约定谁的 PR 先合并，另一人同步 `main` 后重新跑测试。
