# Vivado 工程搭建（Digilent Basys 3）

板子: Digilent Basys 3 (Artix-7 XC7A35T-1CPG236C)
顶层: `top` (src/top.v)

## 1. 新建工程

1. 打开 Vivado → Create Project → Next
2. 起名（如 `cpu_4bit`），路径选 `vivado/proj/` → Next
3. 项目类型选 **RTL Project**，勾上 *Do not specify sources at this time* → Next
4. Boards 选 **Basys3**（如果装了 Digilent Board Files），或手动选器件:
   - **XC7A35T-1CPG236C** → Next → Finish

## 2. 加源文件

1. 左侧 Flow Navigator → Project Manager → **Add Sources** → 选 *Add or Create Design Sources*
2. 点 ➕ → Add Files → 全选 `src/*.v`（17 个文件）→ OK
3. 确认顶层模块自动识别为 `top` → Finish

仿真源文件同理：
1. Add Sources → *Add or Create Simulation Sources*
2. 加 `sim/tb_cpu.v` 和 `sim/tb_alu.v`

## 3. 写 XDC 约束（你自己做）

Add Sources → *Add or Create Constraints* → Create File → 起名 `basys3.xdc`。

### 3.1 端口 → 引脚对照表

Basys 3 的外设接线如下（来自官方 `Basys3_Master.xdc` / Reference Manual），照抄到你新建的 xdc 里：

**时钟**
```
create_clock -period 10.000 -name sys_clk [get_ports clk]
set_property PACKAGE_PIN W5      [get_ports clk]
set_property IOSTANDARD  LVCMOS33 [get_ports clk]
```

**复位（BTNC，U18）**
```
set_property PACKAGE_PIN U18     [get_ports btn_rst]
set_property IOSTANDARD  LVCMOS33 [get_ports btn_rst]
```

**16 个拨码开关**
```
set_property PACKAGE_PIN V17  [get_ports {sw[0]}]    V16  [get_ports {sw[1]}]
set_property PACKAGE_PIN W16  [get_ports {sw[2]}]    W17  [get_ports {sw[3]}]
set_property PACKAGE_PIN W15  [get_ports {sw[4]}]    V15  [get_ports {sw[5]}]
set_property PACKAGE_PIN W14  [get_ports {sw[6]}]    W13  [get_ports {sw[7]}]
set_property PACKAGE_PIN V2   [get_ports {sw[8]}]    T3   [get_ports {sw[9]}]
set_property PACKAGE_PIN T2   [get_ports {sw[10]}]   R3   [get_ports {sw[11]}]
set_property PACKAGE_PIN W2   [get_ports {sw[12]}]   U1   [get_ports {sw[13]}]
set_property PACKAGE_PIN T1   [get_ports {sw[14]}]   R2   [get_ports {sw[15]}]
set_property IOSTANDARD LVCMOS33 [get_ports {sw[*]}]
```
（格式：一条 `set_property PACKAGE_PIN <脚号> [get_ports {sw[N]}]`，最后一条 `IOSTANDARD` 批量约束）

**16 个 LED**
```
Pin → sw[n]       Pin → sw[n]
U16 → led[0]      E19 → led[1]      U19 → led[2]      V19 → led[3]
W18 → led[4]      U15 → led[5]      U14 → led[6]      V14 → led[7]
V13 → led[8]      V3  → led[9]      W3  → led[10]     U3  → led[11]
P3  → led[12]     N3  → led[13]     P1  → led[14]     L1  → led[15]
set_property IOSTANDARD LVCMOS33 [get_ports {led[*]}]
```

**七段数码管（4 位共阳极）**
```
段选 (阴极, 低有效) seg[6]=a ... seg[0]=g:
W7 → seg[6]      W6 → seg[5]      U8 → seg[4]      V8 → seg[3]
U5 → seg[2]      V5 → seg[1]      U7 → seg[0]

位选 (阳极, 低有效):
W4 → an[3]       V4 → an[2]       U4 → an[1]       U2 → an[0]
set_property IOSTANDARD LVCMOS33 [get_ports {seg[*]}]
set_property IOSTANDARD LVCMOS33 [get_ports {an[*]}]
```

**全局配置（加在 xdc 末尾）**
```
set_property CONFIG_VOLTAGE 3.3                      [current_design]
set_property CFGBVS         VCCO                     [current_design]
set_property BITSTREAM.GENERAL.COMPRESS TRUE         [current_design]
```

### 3.2 约束写法模板

每一条约束 = `set_property PACKAGE_PIN <脚号> [get_ports {<顶层端口名>}]`

写一组端口（比如 16 个 LED）时最后一条把端口缩写批量设 IOSTANDARD：
`set_property IOSTANDARD LVCMOS33 [get_ports {led[*]}]`

> 用 `[*]` 匹配 `led[0]..led[15]`；`seg[*]` 同理。

## 4. 跑通一次完整流程

1. **综合**：Flow Navigator → Synthesis → Run Synthesis  
2. **布局布线**：Synthesis 完成后 → Run Implementation  
3. **生成比特流**：Generate Bitstream  
4. **烧录**：
   - 用 USB 线连 Basys 3，打开板子电源
   - Flow Navigator → Open Hardware Manager → Open Target → Auto Connect
   - Program Device → 选 `.bit` 文件 → Program

## 5. 板上观察

| 显示 | 含义 |
|---|---|
| LED[3:0]   | OUT 口（OUT 指令输出） |
| LED[7:4]   | ACC 累加器 |
| LED[11:8]  | PC 程序计数器 |
| LED[12]    | halted（停机指示） |
| LED[13]    | Z 标志 |
| LED[14]    | C 标志 |
| LED[15]    | sw[15] 回显 |
| 数码管 0   | ACC（右位） |
| 数码管 1   | PC |
| 数码管 2   | IR 低 4 位 |
| 数码管 3   | IR 高 4 位（opcode） |

| 输入 | 用途 |
|---|---|
| BTNC 按键 | 复位 |
| sw[3:0]    | IN 指令数据 |
| sw[15]     | 0=慢速(~1.5Hz) / 1=全速(100MHz) |

## 6. 其它注意事项

- Vivado 工程文件（.xpr、.runs、.srcs 等）不要加入 Git，已在 `.gitignore` 排除——只归档 `src/ sim/ docs/`。
- 如果仿真报了 `multiple drivers`，检查 Sources 里是否同时加了 Vivado 自动生成的 `..._stub.v` 之类文件，只保留你自己写的 17 个 `.v`。
- 跑全部 `src/*.v` 一起编译仿真时 top 里有时序时钟分频，等待时间较长——用 `tb_cpu.v` 仿真时会绕过 clk_div 直接给 100 MHz 快钟。
