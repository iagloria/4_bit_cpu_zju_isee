# 4-bit CPU 项目（数字系统设计 Project 2）

用结构化 Verilog 描述并在 Xilinx FPGA 上实现一个 **4 位累加器架构 CPU**。
工程划分清晰，所有源文件可仿真、可综合、可上板。

```
project2/
├── src/                  # 综合用源文件（17 个 .v 文件）
│   ├── full_adder.v        # 1-bit 全加器（门级）
│   ├── adder4.v            # 4-bit 行波加/减法器
│   ├── mux2_4.v / mux4_4.v # 多路选择器（门级）
│   ├── alu.v               # 4-bit ALU
│   ├── reg4.v / reg8.v     # 通用寄存器
│   ├── pc.v                # 程序计数器
│   ├── flags.v             # Z/C 标志寄存器
│   ├── rom.v               # 16×8 程序 ROM
│   ├── ram.v               # 16×4 数据 RAM
│   ├── controller.v        # 三段式状态机控制器
│   ├── cpu.v               # CPU 核（数据通路 + 控制器）
│   ├── clk_div.v           # 时钟分频
│   ├── seg7.v              # 七段译码
│   └── top.v               # 板级顶层（含 LED / 数码管驱动）
├── sim/                  # 仿真测试
│   ├── tb_alu.v            # ALU 单元测试
│   └── tb_cpu.v            # CPU 集成测试
├── vivado/               # Vivado 工程目录（自己建，加 XDC）
│   └── README.md
└── docs/                 # 文档
    ├── 设计文档.md
    ├── 使用说明.md
    └── ISA.md
```

## 快速开始

### 1. 仿真（任选其一）

**iverilog（命令行）**
```bash
cd project2
iverilog -o tb_cpu.out src/*.v sim/tb_cpu.v
vvp tb_cpu.out
```

**Vivado 仿真**
1. 新建工程，把 `src/*.v` 加为 Design Sources，`sim/*.v` 加为 Simulation Sources
2. 设 `tb_cpu` 为仿真顶层，Run Simulation → Run Behavioral Simulation

### 2. 上板综合
1. 同上把 `src/*.v` 加进工程，顶层选 `top`
2. 加上你板子对应的 XDC 约束文件（参考 `vivado/README.md`）
3. Generate Bitstream → Program Device

### 3. 板上演示
按下复位键 → 拨 sw[15] 选时钟速度（0=慢速观察，1=全速）→
看 LED 和数码管。默认程序计算 5+3=8 在 OUT 口（LED[3:0]）输出。

## 文档导航

- [指令集参考 docs/ISA.md](docs/ISA.md)
- [设计文档（架构 / 数据通路 / 时序）docs/设计文档.md](docs/设计文档.md)
- [使用说明（程序编写 / 板上操作）docs/使用说明.md](docs/使用说明.md)
