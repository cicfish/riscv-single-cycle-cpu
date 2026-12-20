# RISC-V 单周期 CPU

用 Verilog 实现的 32 位单周期处理器，支持 RV32I 的 9 条指令。测试程序对 5 个有符号整数做冒泡排序，用 Vivado 2019.2 行为仿真和 RARS 1.6 逐指令对照。

[实验报告（PDF）](docs/report.pdf) · [CPU 顶层](SingleCycleCPU/src/single_cycle_cpu.v) · [排序程序](SingleCycleCPU/sort5.asm) · [逐指令对照表](SingleCycleCPU/results/table5_all_steps.csv)

## 运行仿真

1. 克隆仓库或下载并解压 ZIP。建议将工程放在较短的英文路径下。
2. 在 Vivado 2019.2 中打开 `SingleCycleCPU/single_cycle_cpu.xpr`，保持默认仿真集 `sim_1`。
3. 选择 **Run Simulation → Run Behavioral Simulation**。控制台应显示 `CPU_TEST_PASS case=random steps=103`。

默认输入为 `[23, -7, 0, 15, 3]`，排序结果为 `[-7, 0, 3, 15, 23]`。第一次交换时，95 ns 的上升沿把 -7 写入 `0x10010000`，105 ns 的上升沿把 23 写入 `0x10010004`。

在 RARS 1.6 里选择 RV32 和 Default 内存布局，汇编 `sort5.asm`，在 `0x00400044` 处设置断点。运行至断点后，查看数据区 `0x10010000` 起的 5 个字。仿真平台额外执行一次结束处的自跳转，数组保持不变。

## 指令与测试

| 功能 | 指令 |
| --- | --- |
| 算术与逻辑 | ADD、SUB、ADDI、ORI、LUI |
| 访存 | LW、SW |
| 条件分支 | BEQ、BLT |

修改 [current_case.txt](SingleCycleCPU/current_case.txt) 的第一行后，关闭当前仿真并重新运行。排序用例有 `random`、`ascending`、`descending`、`duplicates`、`equal`、`signed`、`extremes` 和 `reference`。`instruction` 用于检查全部 9 条指令。

| 仿真集 | 顶层模块 | 已验证的结果 |
| --- | --- | --- |
| sim_1 | tb_cpu | 8 组排序和 1 组指令测试，共 854 步，与 RARS 逐步一致 |
| sim_modules | tb_modules | 158 项模块检查通过 |
| sim_directed | tb_cpu_directed | 49 项集成检查通过 |

[仿真记录](SingleCycleCPU/results/simulation.txt) 和 [默认用例波形](SingleCycleCPU/results/simulation.vcd) 均来自行为仿真。未进行 FPGA 上板验证。

## 工程文件

- [src](SingleCycleCPU/src) 包含 9 个设计模块和 3 个测试平台。
- `sort5.asm` 和 `instruction_test.asm` 分别对应 `text.txt` 中的十六进制指令和 `test_binary.txt` 中的二进制指令。
- `data.txt` 的前 256 个字是默认数据存储器镜像，随后 8 组数据各覆盖数组的 5 个字。

## 参考资料

- [RARS 1.6](https://github.com/TheThirdOne/rars/releases/tag/v1.6)
- [BIT-CS-UnderGraduate 单周期 CPU 实验](https://github.com/fan2goa1/BIT-CS-UnderGraduate/tree/000b562c54889f2f3e90971b500b9388e1487dac/大三下/计算机组成与体系结构/exp/lab_2) 提供了报告结构和参考输入 `[4, 2, 5, 1, 3]`。
