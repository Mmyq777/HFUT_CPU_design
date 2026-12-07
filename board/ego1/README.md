# EGO1 Type-C 单周期 CPU 上板说明

本目录为现有 32 位 MIPS 单周期 CPU 增加 EGO1 板级接口。原工程仍在
`D:/My_CPU/addr_4bit/addr_4bit.xpr`，上板工程单独放在 `board/ego1/build`。
目标器件：`xc7a35tcsg324-1`。系统输入时钟为 P17 上的 100 MHz。

## 1. 已准备的文件

| 文件 | 用途 |
| --- | --- |
| `ego1_top.v` | 1 MHz 全局 CPU 时钟、上电复位、输入同步、执行使能和 LED 显示 |
| `button_debounce.v` | 单步键消抖，长按仅产生一次执行脉冲 |
| `ego1.xdc` | Type-C 版时钟、按键、拨码和 16 个 LED 引脚约束 |
| `create_project.tcl` | 创建或打开独立上板工程 |
| `simulate.tcl` | 运行原有 CPU 集成测试与新增板级测试 |
| `build.tcl` | 综合、实现、生成 bit，并检查 setup/hold 时序 |
| `tb_ego1_top.v` | 验证单步、消抖、暂停写入、复位、显示和自动运行 |

CPU 顶层新增可选 `USE_CLOCK_ENABLE` 参数、`cpu_ce` 输入和写回调试输出。
默认参数为 0，原有具名端口仿真实例仍按每周期一条指令执行。
板级实例将参数设为 1，暂停时同时禁止 PC 更新、寄存器写回和 DMEM 写入。
低速时钟经 BUFG 分发；XDC 声明 100 分频生成时钟，不屏蔽 CPU 内部数据路径。

## 2. 接线和下载

1. 用支持数据传输的 Type-C 线连接板上的 USB-UART/JTAG 接口和电脑，打开板上电源。
   不需要连接额外杜邦线。按厂商注意事项，操作前释放静电，USB 插拔时轻插轻拔、避免扭动接口。
2. 用 Vivado 2024.2 打开 `D:/My_CPU/board/ego1/build/ego1_cpu.xpr`。
3. 进入 **Open Hardware Manager → Open Target → Auto Connect**。
4. 对识别到的 `xc7a35t` 右键，选择 **Program Device**。
5. 在 **Bitstream File** 中选择：

   `D:/My_CPU/board/ego1/build/ego1_cpu.runs/impl_1/ego1_top.bit`

6. 此工程未加入 ILA，**Debug probes file** 留空，点击 **Program**。

本次使用 JTAG 下载到 FPGA，断电后需要重新下载；未写入 SPI Flash。
若 Auto Connect 无法识别器件，先检查板上电源、数据线及 Vivado 下载线驱动。
不要把 USB-A 的 PS/2 接口当成下载接口。

## 3. 按键与开关

这里的复位使用通用按键 **S1/PB1**，单步使用 **S0/PB0**，均为按下高电平。
请按板上的 S0/S1 或 PB0/PB1 标识寻找按键；PROG 配置清除键不参与本设计。

| 控件 | 功能 |
| --- | --- |
| S0 / PB0 | 手动模式下，每按一次执行一条指令；需松开后再按 |
| S1 / PB1 | 复位 PC、寄存器堆和调试记录；不清空 DMEM |
| SW0 = 0 | 手动单步 |
| SW0 = 1 | 自动运行，每秒执行 2 条指令 |
| SW2:SW1 = 00 | LED 显示当前 PC，即下一条待执行指令的地址 |
| SW2:SW1 = 01 | LED 显示最近一次写入非零寄存器的数据 |
| SW2:SW1 = 10 | LED 显示当前取出的机器指令 |
| SW2:SW1 = 11 | LED[15:11] 为最近写回寄存器号，LED[10:0] 为已执行条数 |
| SW3 = 0 / 1 | 选择所显示 32 位数据的低 16 位 / 高 16 位 |

SW0 到 SW3 使用板上独立拨码开关，不是 8 位 DIP 开关。
开关的 0/1 表示 FPGA 读到的电平，可通过切换显示验证；不要仅凭拨动方向判断。
LED 高电平点亮；LED[0:7] 对应 D1_0 到 D1_7，LED[8:15] 对应 D2_0 到 D2_7。
LED 显示二进制，不是数码管上的十进制数字。

## 4. 第一次上板验证

当前 `program.mem` 仍使用原来的四条程序：

```text
PC=0x00: 20010005    addi $1,$0,5
PC=0x04: 20020003    addi $2,$0,3
PC=0x08: 00221820    add  $3,$1,$2
PC=0x0C: 08000003    j    0x0C
```

先将 SW0、SW2、SW3 置 0，SW1 置 1，选择“手动、写回数据低 16 位”。
按一次 S1 复位，再依次按 S0，每次至少按住约 10 ms 并充分松开：

| S0 按下次数 | 最近写回寄存器 | LED 十六进制值 | 低位 LED 点亮情况 | 当前 PC |
| --- | --- | --- | --- | --- |
| 0（刚复位） | 无 | 0000 | 全灭 | 0000 |
| 1 | $1 | 0005 | LED0、LED2 | 0004 |
| 2 | $2 | 0003 | LED0、LED1 | 0008 |
| 3 | $3 | 0008 | LED3 | 000C |
| 4 及以后 | 保留 $3 | 0008 | LED3 | 000C |

然后将 SW1 也置 0，查看 PC；应停在 `0x000C`，即 LED2 和 LED3 亮。
此时的停留是程序中的自跳转，属于预期行为。

验证自动运行：设置 SW0=1，再按 S1 复位。约 1.5 秒后三条运算完成，PC 到 `0x000C`，
写回显示保持 8。若选择执行条数显示，可看到自跳转仍在持续执行。SW0 置 0 后暂停。

## 5. 重新仿真和生成

在 PowerShell 中执行：

```powershell
Set-Location D:\My_CPU\board\ego1
& 'E:\Xilinx\Vivado\2024.2\bin\vivado.bat' -mode batch -source simulate.tcl
& 'E:\Xilinx\Vivado\2024.2\bin\vivado.bat' -mode batch -source build.tcl
```

修改指令程序后需重新综合、实现并下载 bit；`program.mem` 的内容在生成 bit 时初始化到硬件中，
电脑上修改该文件不会直接改变已经下载的 FPGA。
Vivado 会针对 ROM 中的固定程序优化电路，因此本次资源和时序结果只适用于当前程序。
原有测试为 25 项检查，新增板级测试为 24 项检查；这不代表已经覆盖全部 32 条指令。
DMEM 没有复位清零逻辑，运行其他程序时应先写后读。

若修改 `CLOCK_HALF_PERIOD`，必须同步修改 `ego1.xdc` 中的 `-divide_by`，
并按新的 CPU 时钟频率调整消抖和自动执行参数。

## 6. 资料核对

- 厂商 Type-C 版用户手册 v2.2：https://e-elements.readthedocs.io/zh/ego1_v2.2/EGo1.html
  （器件、时钟、按钮电平、引脚和 LED 极性）
- 用户提供的 `EGo1使用注意事项v1.1.pdf` 第 2、3 页：上电和 Hardware Manager 下载流程。
- 用户提供的 `EGO1快速上手指南v0707.pdf` 第 7、10 页：P17 时钟和 USB 接口介绍；
  其中部分文字使用旧版双 Micro-USB 接口，本工程按用户确认的 Type-C 版连接。

本次准备阶段未连接实物板，硬件上的按键、LED 和下载结果仍需按第 4 节现场验证。

## 7. 本次验证结果

- Vivado 2024.2：原 CPU 集成测试 25 项通过，板级测试 24 项通过。
- 综合、布局布线、bit 生成成功；setup、hold 和脉宽检查满足约束，内部无未约束端点。
- 默认 DRC 报告保留 1 项 `PDRC-132` LUT 配对警告；未屏蔽警告，bit 生成检查无错误。
- 详细报告：本目录下 `timing_summary.rpt`、`utilization.rpt`、`drc.rpt`。
- 实物下载和 LED 结果尚未验证。
