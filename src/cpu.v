// =============================================================================
// cpu.v  -  4-bit CPU core (data-path + controller wired together)
// -----------------------------------------------------------------------------
// Block diagram:
//
//      +-----+   addr=PC    +-----+
//      | PC  |------------->| ROM |---- instr[7:0] -->+-----+
//      +-----+              +-----+                   | IR  |
//        ^                                            +-----+
//        |jmp_addr=IR[3:0]                              |  |
//        |                                  opcode -->  |  | imm/addr
//        |                                              |  |
//        |              +-------- controller -----------+  |
//        |              |    (state, opcode, flags)        |
//        |              v                                  |
//        |       control signals                           |
//        |                                                 v
//        |    +-----+                +---+    +-----+
//        |    | RAM |<-- addr -------|   |    | SW  | (input port)
//        |    +-----+                +---+    +-----+
//        |       |                                |
//        |       +---->[ALU B mux]<-- imm ---     |
//        |              |                         |
//        |   ACC ------>[ALU A]                   |
//        |              |                         |
//        |             ALU ------> y -----+       |
//        |                                |       |
//        |                          +-- ACC src --+
//        |                          v
//        +----------------------- ACC reg ----> OUT-port reg
// =============================================================================
`timescale 1ns/1ps

module cpu (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [3:0] sw_in,      // IN instruction source
    output wire [3:0] out_port,   // OUT instruction destination
    output wire [3:0] pc_dbg,     // debug: program counter
    output wire [7:0] ir_dbg,     // debug: current instruction
    output wire [3:0] acc_dbg,    // debug: accumulator
    output wire       z_dbg,
    output wire       c_dbg,
    output wire       halted
);

    // ------------------------------------------------------------------
    // Internal wires
    // ------------------------------------------------------------------
    wire [3:0] pc_q;
    wire [7:0] rom_data;
    wire [7:0] ir_q;
    wire [3:0] opcode4 = ir_q[7:4];
    wire [3:0] operand = ir_q[3:0];

    wire [3:0] ram_dout;
    wire [3:0] alu_b;
    wire [3:0] alu_y;
    wire       alu_z, alu_c;
    wire       flag_z, flag_c;

    wire [3:0] acc_q;
    wire [3:0] acc_din;

    // Control signals from FSM
    wire       ir_load;
    wire       acc_load;
    wire       flag_en;
    wire       ram_we;
    wire       out_en;
    wire       pc_inc;
    wire       pc_load;
    wire [2:0] alu_op;
    wire       alu_b_sel;
    wire       acc_src_sel;

    // ------------------------------------------------------------------
    // Program counter and ROM
    // ------------------------------------------------------------------
    pc u_pc (
        .clk    (clk),
        .rst_n  (rst_n),
        .pc_inc (pc_inc),
        .pc_load(pc_load),
        .d      (operand),
        .q      (pc_q)
    );

    rom u_rom (
        .addr(pc_q),
        .data(rom_data)
    );

    // ------------------------------------------------------------------
    // Instruction register
    // ------------------------------------------------------------------
    reg8 u_ir (
        .clk  (clk),
        .rst_n(rst_n),
        .en   (ir_load),
        .d    (rom_data),
        .q    (ir_q)
    );

    // ------------------------------------------------------------------
    // Data RAM (addressed by IR[3:0])
    // ------------------------------------------------------------------
    ram u_ram (
        .clk (clk),
        .we  (ram_we),
        .addr(operand),
        .din (acc_q),
        .dout(ram_dout)
    );

    // ------------------------------------------------------------------
    // ALU B mux : RAM data vs. immediate
    // ------------------------------------------------------------------
    mux2_4 u_alu_b_mux (
        .d0 (ram_dout),
        .d1 (operand),
        .sel(alu_b_sel),
        .y  (alu_b)
    );

    // ------------------------------------------------------------------
    // ALU
    // ------------------------------------------------------------------
    alu u_alu (
        .a    (acc_q),
        .b    (alu_b),
        .op   (alu_op),
        .y    (alu_y),
        .zero (alu_z),
        .carry(alu_c)
    );

    // ------------------------------------------------------------------
    // Accumulator source mux : ALU output vs. switch input (IN instr)
    // ------------------------------------------------------------------
    mux2_4 u_acc_src_mux (
        .d0 (alu_y),
        .d1 (sw_in),
        .sel(acc_src_sel),
        .y  (acc_din)
    );

    // ------------------------------------------------------------------
    // ACC register
    // ------------------------------------------------------------------
    reg4 u_acc (
        .clk  (clk),
        .rst_n(rst_n),
        .en   (acc_load),
        .d    (acc_din),
        .q    (acc_q)
    );

    // ------------------------------------------------------------------
    // Output port latch (drives external pins on OUT instruction)
    // ------------------------------------------------------------------
    reg4 u_outport (
        .clk  (clk),
        .rst_n(rst_n),
        .en   (out_en),
        .d    (acc_q),
        .q    (out_port)
    );

    // ------------------------------------------------------------------
    // Flag register
    // ------------------------------------------------------------------
    //   For IN instruction we still want Z to reflect the input value, so
    //   feed the flag register from the *acc_din* path's zero/carry.  For
    //   IN we mux the zero detect manually; carry stays whatever ALU said.
    wire in_zero = ~(sw_in[0] | sw_in[1] | sw_in[2] | sw_in[3]);
    wire z_to_latch = acc_src_sel ? in_zero : alu_z;
    wire c_to_latch = acc_src_sel ? 1'b0    : alu_c;

    flags u_flags (
        .clk    (clk),
        .rst_n  (rst_n),
        .flag_en(flag_en),
        .z_in   (z_to_latch),
        .c_in   (c_to_latch),
        .z      (flag_z),
        .c      (flag_c)
    );

    // ------------------------------------------------------------------
    // Controller (FSM)
    // ------------------------------------------------------------------
    controller u_ctrl (
        .clk        (clk),
        .rst_n      (rst_n),
        .opcode     (opcode4),
        .flag_z     (flag_z),
        .flag_c     (flag_c),
        .ir_load    (ir_load),
        .acc_load   (acc_load),
        .flag_en    (flag_en),
        .ram_we     (ram_we),
        .out_en     (out_en),
        .pc_inc     (pc_inc),
        .pc_load    (pc_load),
        .alu_op     (alu_op),
        .alu_b_sel  (alu_b_sel),
        .acc_src_sel(acc_src_sel),
        .halted     (halted)
    );

    // ------------------------------------------------------------------
    // Debug taps
    // ------------------------------------------------------------------
    assign pc_dbg  = pc_q;
    assign ir_dbg  = ir_q;
    assign acc_dbg = acc_q;
    assign z_dbg   = flag_z;
    assign c_dbg   = flag_c;

endmodule
