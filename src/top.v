// =============================================================================
// top.v  —  Basys3 顶层（手动步进 + 自动演示）
// -----------------------------------------------------------------------------
// === 模式选择 ===
//   sw[13]=1 → 硬件自检    sw[13]=0 → CPU 演示
//   sw[14]=0 → 手动步进    sw[14]=1 → 自动运行
//   sw[15]=0 → 慢速        sw[15]=1 → 极速
//
// === 按键 ===
//   BTNC (中) : 复位
//   BTNR (右) : 步进（手动模式下按一下→CPU执行一条指令）
//
// === 数码管 4 位 ===
//   digit 3 (左) : PC — 当前执行到第几步
//   digit 2       : ACC — 累加器当前值
//   digit 1       : sw[3:0] — 你拨的输入
//   digit 0 (右) : OUT — 运算结果
//
// === LED ===
//   LED[3:0]   = OUT 结果
//   LED[7:4]   = sw[3:0] 输入回显
//   LED[8]     = ADD 运算指示灯
//   LED[9]     = SUB 运算指示灯
//   LED[10]    = AND 运算指示灯
//   LED[11]    = OR 运算指示灯
//   LED[12]    = Z — 结果为零标志
//   LED[13]    = C — 进位/借位标志
//   LED[14]    = 步进闪烁（手动模式下每按一下闪一下）
//   LED[15]    = 自动模式下亮
//
// === 典型用法 ===
//   sw[13]=0  sw[14]=0  sw[15]=0
//   1. 拨 sw[3:0] = 第一个操作数（比如 5）
//   2. 按 BTNR → CPU 执行 PC=0 (IN)，读入 5
//   3. 按 BTNR → PC=1 (STA)，存入内存
//   4. 拨 sw[3:0] = 第二个操作数（比如 3）
//   5. 按 BTNR → PC=2 (IN)，读入 3
//   6. 继续按 BTNR 逐步观察 ADD → SUB → AND → OR 的结果
// =============================================================================
`timescale 1ns/1ps

module top (
    input  wire        clk,
    input  wire        btn_rst,      // BTNC — 复位
    input  wire        btn_step,     // BTNR — 步进（手动模式）
    input  wire [15:0] sw,
    output wire [15:0] led,
    output wire [6:0]  seg,
    output wire [3:0]  an
);

    // ======================================================================
    // 1. 复位同步器（BTNC / U18）
    // ======================================================================
    reg [7:0] rst_sr;
    always @(posedge clk) begin
        if (btn_rst)
            rst_sr <= 8'h00;
        else if (rst_sr != 8'hFF)
            rst_sr <= {rst_sr[6:0], 1'b1};
    end
    wire rst_n = rst_sr[7];

    // ======================================================================
    // 2. 步进按键消抖 + 上升沿检测（BTNR / T17）
    //    消除机械抖动（约 80ns），每次按下产生一个单周期脉冲
    // ======================================================================
    reg  [7:0] btn_db;
    always @(posedge clk) begin
        if (!rst_n)
            btn_db <= 8'h00;
        else
            btn_db <= {btn_db[6:0], btn_step};
    end
    // 检测稳定上升沿：前 4 拍全低、后 4 拍全高 = 按键稳定按下
    wire btn_posedge = (btn_db[7:4] == 4'b1111) && (btn_db[3:0] == 4'b0000);

    // 步进闪烁 LED：每次按键产生一个约 0.1s 的脉冲
    reg [23:0] flash_cnt;
    wire flash_on = (flash_cnt > 0);
    always @(posedge clk) begin
        if (!rst_n)
            flash_cnt <= 24'd0;
        else if (btn_posedge)
            flash_cnt <= 24'd10_000_000;   // 100ms @ 100MHz
        else if (flash_cnt > 0)
            flash_cnt <= flash_cnt - 1'b1;
    end

    // ======================================================================
    // 3. 时钟生成：自动 slow_clk + 手动步进
    // ======================================================================
    wire slow_clk;
    clk_div #(.DIV_BITS(25)) u_div (
        .clk_in (clk),
        .rst_n  (rst_n),
        .clk_out(slow_clk)
    );

    // 手动模式：btn_posedge 触发一次时钟翻转 → CPU 走一步
    // 自动模式：slow_clk 直接给 CPU
    // 极速模式：clk (100MHz)
    wire manual_mode = !sw[14];           // sw[14]=0 → 手动步进
    wire auto_mode   =  sw[14];           // sw[14]=1 → 自动运行

    reg manual_clk;
    always @(posedge clk) begin
        if (!rst_n)
            manual_clk <= 1'b0;
        else if (manual_mode && btn_posedge)
            manual_clk <= ~manual_clk;    // 每按一下翻转 → 一个完整周期
        else if (manual_mode)
            manual_clk <= manual_clk;     // 保持不变
        else
            manual_clk <= 1'b0;
    end

    // CPU 时钟选择
    wire cpu_clk;
    assign cpu_clk = sw[15]  ? clk       :   // 极速模式
                     manual_mode ? manual_clk : // 手动步进
                     slow_clk;                 // 自动慢速

    // ======================================================================
    // 4. CPU
    // ======================================================================
    wire [3:0] out_port;
    wire [3:0] pc_dbg;
    wire [7:0] ir_dbg;
    wire [3:0] acc_dbg;
    wire       z_dbg, c_dbg, halted;

    cpu u_cpu (
        .clk     (cpu_clk),
        .rst_n   (rst_n),
        .sw_in   (sw[3:0]),
        .out_port(out_port),
        .pc_dbg  (pc_dbg),
        .ir_dbg  (ir_dbg),
        .acc_dbg (acc_dbg),
        .z_dbg   (z_dbg),
        .c_dbg   (c_dbg),
        .halted  (halted)
    );

    // ======================================================================
    // 5. 运算类型指示
    // ======================================================================
    wire in_add_phase  = (pc_dbg >= 4'h4) && (pc_dbg <= 4'h6);
    wire in_sub_phase  = (pc_dbg >= 4'h7) && (pc_dbg <= 4'h9);
    wire in_and_phase  = (pc_dbg >= 4'hA) && (pc_dbg <= 4'hC);
    wire in_or_phase   = (pc_dbg >= 4'hD) && (pc_dbg <= 4'hF);

    // ======================================================================
    // 6. LED 输出
    // ======================================================================
    wire test_mode = sw[13];

    assign led[3:0]   = test_mode ? sw[3:0]      : out_port;
    assign led[7:4]   = test_mode ? sw[7:4]      : sw[3:0];
    assign led[8]     = test_mode ? 1'b0         : in_add_phase;
    assign led[9]     = test_mode ? 1'b0         : in_sub_phase;
    assign led[10]    = test_mode ? 1'b0         : in_and_phase;
    assign led[11]    = test_mode ? 1'b0         : in_or_phase;
    assign led[12]    = test_mode ? 1'b0         : z_dbg;
    assign led[13]    = test_mode ? 1'b0         : c_dbg;
    assign led[14]    = test_mode ? 1'b0         : flash_on;    // 步进闪烁
    assign led[15]    = test_mode ? 1'b0         : auto_mode;   // 自动模式指示灯

    // ======================================================================
    // 7. 七段数码管
    // ======================================================================
    reg  [16:0] mux_cnt;
    always @(posedge clk) begin
        mux_cnt <= mux_cnt + 1'b1;
    end
    wire [1:0] digit_sel = mux_cnt[16:15];

    reg  [3:0] nib;
    always @(*) begin
        if (test_mode) begin
            case (digit_sel)
                2'b00: nib = 4'h3;
                2'b01: nib = 4'h2;
                2'b10: nib = 4'h1;
                2'b11: nib = 4'h0;
            endcase
        end else begin
            case (digit_sel)
                2'b00: nib = out_port;   // digit 0 (右) = 结果
                2'b01: nib = sw[3:0];    // digit 1      = 你的输入
                2'b10: nib = acc_dbg;    // digit 2      = 累加器
                2'b11: nib = pc_dbg;     // digit 3 (左) = 第几步
            endcase
        end
    end

    seg7 u_seg7 (.bin(nib), .seg(seg));

    reg [3:0] an_r;
    always @(*) begin
        case (digit_sel)
            2'b00: an_r = 4'b1110;
            2'b01: an_r = 4'b1101;
            2'b10: an_r = 4'b1011;
            2'b11: an_r = 4'b0111;
        endcase
    end
    assign an = an_r;

endmodule
