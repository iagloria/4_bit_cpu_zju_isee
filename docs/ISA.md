# 指令集架构 (ISA) 参考

## 1. 总体规格

| 属性 | 值 |
|---|---|
| 数据宽度 | 4 bit |
| 指令宽度 | 8 bit |
| 寻址空间 | 16 字（程序）+ 16 字（数据），Harvard 架构 |
| 寄存器 | ACC（累加器，4-bit）、PC（程序计数器，4-bit）、IR（指令寄存器，8-bit） |
| 标志位 | Z（结果为零）、C（进位 / 借位 / 移出位） |
| 输入输出 | IN 端口（4 拨码开关）、OUT 端口（4 LED） |

## 2. 指令格式

```
位:  7 6 5 4 | 3 2 1 0
    [ 操作码 |  操作数 ]
       OP        addr / imm
```

- 操作码占高 4 位，操作数占低 4 位
- 对访存类指令操作数是 4 位地址（0~15）
- 对 LDI 操作数是 4 位立即数
- 对跳转类指令操作数是跳转目标地址
- 对单字节指令（NOP / OUT / IN / SHL / HLT）操作数被忽略

## 3. 指令一览

| Opcode (bin) | Hex 高位 | 助记符  | 操作                              | 影响标志 |
|--------------|---------|---------|----------------------------------|----------|
| 0000         | 0x      | NOP     | 空操作                           | -        |
| 0001         | 1x      | LDA m   | ACC ← MEM[m]                     | Z        |
| 0010         | 2x      | STA m   | MEM[m] ← ACC                     | -        |
| 0011         | 3x      | ADD m   | ACC ← ACC + MEM[m]               | Z, C     |
| 0100         | 4x      | SUB m   | ACC ← ACC − MEM[m]               | Z, C     |
| 0101         | 5x      | AND m   | ACC ← ACC & MEM[m]               | Z        |
| 0110         | 6x      | OR  m   | ACC ← ACC \| MEM[m]              | Z        |
| 0111         | 7x      | XOR m   | ACC ← ACC ^ MEM[m]               | Z        |
| 1000         | 8x      | JMP a   | PC ← a                           | -        |
| 1001         | 9x      | JZ  a   | if Z = 1 then PC ← a             | -        |
| 1010         | Ax      | JC  a   | if C = 1 then PC ← a             | -        |
| 1011         | Bx      | LDI i   | ACC ← i (4-bit 立即数)            | Z        |
| 1100         | Cx      | OUT     | OUT 口 ← ACC                     | -        |
| 1101         | Dx      | IN      | ACC ← SW(开关 sw[3:0])           | Z        |
| 1110         | Ex      | SHL     | ACC ← ACC << 1，C ← 原 ACC[3]    | Z, C     |
| 1111         | Fx      | HLT     | 停机                             | -        |

注：「`x`」是操作数，对单字节指令置 `0` 即可（汇编时统一写成 `Cx=C0`，`Fx=F0` 等）。

## 4. 标志语义

- **Z (Zero)**：当 ACC 被一条指令更新后，Z = (ACC == 0)
- **C (Carry)**：
  - ADD：标准无符号进位
  - SUB：使用补码加法，C = 1 表示「无借位」（即 ACC ≥ MEM[m]），与多数 RISC 约定一致
  - SHL：移出的最高位
  - 其他不更新 C 的指令将 C 置 0

## 5. 编程示例

### 5.1 计算 5 + 3 并输出（ROM 默认程序）

```
addr  hex   asm                comment
----  ----  -----------------  -------------------------------
 0    B5    LDI 5              ACC = 5
 1    20    STA 0              MEM[0] = 5
 2    B3    LDI 3              ACC = 3
 3    21    STA 1              MEM[1] = 3
 4    10    LDA 0              ACC = MEM[0] = 5
 5    31    ADD 1              ACC = 5 + 3 = 8
 6    22    STA 2              MEM[2] = 8
 7    C0    OUT                OUT 口 ← 8
 8    E0    SHL                ACC = 0, C = 1 (8<<1 在 4-bit 里溢出)
 9    A0    JC  0              C=1，跳回地址 0 重启
 A    F0    HLT                若 C=0 则停机（理论上不会到达）
```

### 5.2 读开关回显到 LED（无限循环）

```
addr  hex   asm                comment
----  ----  -----------------  -------------------------------
 0    D0    IN                 ACC = sw[3:0]
 1    C0    OUT                OUT 口 ← ACC
 2    80    JMP 0              回头
```

### 5.3 倒计时（从 SW 设的初值减到 0）

```
addr  hex   asm                comment
----  ----  -----------------  -------------------------------
 0    D0    IN                 ACC ← 初值
 1    20    STA 0              MEM[0] ← 初值
 2    B1    LDI 1              ACC ← 1
 3    21    STA 1              MEM[1] ← 1
 4    10    LDA 0              ACC ← MEM[0]
 5    C0    OUT                显示当前值
 6    41    SUB 1              ACC -= 1
 7    20    STA 0              存回
 8    94    JZ  4   ; 注：JZ 跳到 0xF（HLT）需要把 4 换成对应地址
 9    84    JMP 4              否则继续循环
 A    F0    HLT
```

## 6. 修改 ROM 程序

直接编辑 `src/rom.v` 里的 case 语句，把每个地址对应的 8 bit 改成你想要的指令编码。
重新综合即可。仿真时也可以用 `$readmemh` 加载外部 hex 文件——参考 `sim/tb_cpu.v`。
