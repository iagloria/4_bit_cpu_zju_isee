// =============================================================================
// rom.v  —  全能演示程序（不需改代码，拨开关即可验证所有功能）
// -----------------------------------------------------------------------------
// 数据设置阶段 (PC=0~3):
//   PC=0,1 → 读 sw[3:0] 作为操作数 A
//   PC=2,3 → 读 sw[3:0] 作为操作数 B
// 自动演示阶段 (PC=4~15):
//   PC=4,5,6  → A+B  → OUT 显示和
//   PC=7,8,9  → A-B  → OUT 显示差
//   PC=A,B,C  → A&B  → OUT 显示按位与
//   PC=D,E,F  → A|B  → OUT 显示按位或
//   (XOR / SHL 可以通过改地址 D,E 的指令切换)
//
// PC 是 4-bit 自动回绕：15→0。所以演示无限循环。
// 慢速下每步约 2 秒，一个完整循环约 32 秒。
//
// 操作: sw[14]=0, sw[15]=0, 拨 sw[3:0], 看数码管
// =============================================================================
`timescale 1ns/1ps

module rom (
    input  wire [3:0] addr,
    output reg  [7:0] data
);

    always @(*) begin
        case (addr)
            // ---- 阶段 1: 读操作数 A ----
            4'h0: data = 8'hD0;   // IN  : ACC = sw[3:0] (你的第一个数)
            4'h1: data = 8'h20;   // STA 0: MEM[0] = A

            // ---- 阶段 2: 读操作数 B ----
            4'h2: data = 8'hD0;   // IN  : ACC = sw[3:0] (你的第二个数)
            4'h3: data = 8'h21;   // STA 1: MEM[1] = B

            // ---- 阶段 3: 自动计算并显示各种结果 ----
            // 运算 1: ADD
            4'h4: data = 8'h10;   // LDA 0 : ACC = A
            4'h5: data = 8'h31;   // ADD 1 : ACC = A + B
            4'h6: data = 8'hC0;   // OUT   : LED[3:0] = A+B

            // 运算 2: SUB
            4'h7: data = 8'h10;   // LDA 0 : ACC = A
            4'h8: data = 8'h41;   // SUB 1 : ACC = A - B   ← 想改 XOR? 换成 8'h71
            4'h9: data = 8'hC0;   // OUT   : LED[3:0] = A-B

            // 运算 3: AND
            4'hA: data = 8'h10;   // LDA 0 : ACC = A
            4'hB: data = 8'h51;   // AND 1 : ACC = A & B   ← 想改 SHL? 换成 8'hE0(但要调整)
            4'hC: data = 8'hC0;   // OUT   : LED[3:0] = A&B

            // 运算 4: OR
            4'hD: data = 8'h10;   // LDA 0 : ACC = A
            4'hE: data = 8'h61;   // OR 1  : ACC = A | B
            4'hF: data = 8'hC0;   // OUT   : LED[3:0] = A|B
            // PC 4-bit 自然回绕: 15 → 0, 回到 IN 重新读你的新数据

            default: data = 8'h00;
        endcase
    end

endmodule
