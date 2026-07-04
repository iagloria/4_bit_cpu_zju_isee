// =============================================================================
// controller.v  -  3-state FSM control unit (FETCH -> DECODE -> EXECUTE)
// -----------------------------------------------------------------------------
// One instruction completes every 3 clock cycles (except HLT, which stalls).
//
//   S_FETCH   : IR <- ROM[PC]                  (ir_load = 1)
//   S_DECODE  : opcode is now stable on IR[7:4]; address/imm on IR[3:0]
//   S_EXECUTE : drive the right control strobes for that opcode, then
//               PC <- PC + 1   (or PC <- IR[3:0] for jumps)
//
// All outputs are pure functions of (state, opcode, flags) -> classic Moore /
// micro-coded style.  This keeps the data-path stable for one full cycle.
//
// Opcode map (matches docs/ISA.md):
//   0000 NOP   0001 LDA   0010 STA   0011 ADD
//   0100 SUB   0101 AND   0110 OR    0111 XOR
//   1000 JMP   1001 JZ    1010 JC    1011 LDI
//   1100 OUT   1101 IN    1110 SHL   1111 HLT
// =============================================================================
`timescale 1ns/1ps

module controller (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [3:0] opcode,    // IR[7:4]
    input  wire       flag_z,
    input  wire       flag_c,

    // --- data-path control strobes (active high) ---------------------------
    output reg        ir_load,    // load IR from ROM
    output reg        acc_load,   // load ACC from ALU output
    output reg        flag_en,    // latch new Z/C from ALU
    output reg        ram_we,     // RAM write enable
    output reg        out_en,     // latch OUT-port from ACC
    output reg        pc_inc,
    output reg        pc_load,
    output reg [2:0]  alu_op,     // ALU function select
    output reg        alu_b_sel,  // 0=RAM data, 1=immediate (IR[3:0])
    output reg        acc_src_sel,// 0=ALU, 1=switch input (IN instruction)
    output reg        halted      // status flag, drives LED
);

    // ---------------------------------------------------------------------
    // State encoding
    // ---------------------------------------------------------------------
    localparam S_FETCH   = 2'b00;
    localparam S_DECODE  = 2'b01;
    localparam S_EXECUTE = 2'b10;
    localparam S_HALT    = 2'b11;

    reg [1:0] state, next_state;

    // ---------------------------------------------------------------------
    // Opcode constants
    // ---------------------------------------------------------------------
    localparam OP_NOP = 4'h0, OP_LDA = 4'h1, OP_STA = 4'h2, OP_ADD = 4'h3;
    localparam OP_SUB = 4'h4, OP_AND = 4'h5, OP_OR  = 4'h6, OP_XOR = 4'h7;
    localparam OP_JMP = 4'h8, OP_JZ  = 4'h9, OP_JC  = 4'hA, OP_LDI = 4'hB;
    localparam OP_OUT = 4'hC, OP_IN  = 4'hD, OP_SHL = 4'hE, OP_HLT = 4'hF;

    // ---------------------------------------------------------------------
    // State register
    // ---------------------------------------------------------------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            state <= S_FETCH;
        else
            state <= next_state;
    end

    // ---------------------------------------------------------------------
    // Next-state logic
    // ---------------------------------------------------------------------
    always @(*) begin
        case (state)
            S_FETCH  : next_state = S_DECODE;
            S_DECODE : next_state = (opcode == OP_HLT) ? S_HALT : S_EXECUTE;
            S_EXECUTE: next_state = S_FETCH;
            S_HALT   : next_state = S_HALT;       // trap until reset
            default  : next_state = S_FETCH;
        endcase
    end

    // ---------------------------------------------------------------------
    // Output (control-signal) logic - Moore style, derived from (state, op)
    // ---------------------------------------------------------------------
    always @(*) begin
        // default: all strobes off
        ir_load     = 1'b0;
        acc_load    = 1'b0;
        flag_en     = 1'b0;
        ram_we      = 1'b0;
        out_en      = 1'b0;
        pc_inc      = 1'b0;
        pc_load     = 1'b0;
        alu_op      = 3'b000;
        alu_b_sel   = 1'b0;
        acc_src_sel = 1'b0;
        halted      = 1'b0;

        case (state)
            // ---------------------------------------------------------
            S_FETCH: begin
                ir_load = 1'b1;             // IR <- ROM[PC]
            end

            // ---------------------------------------------------------
            S_DECODE: begin
                // Pre-stage ALU select so output is valid when EXECUTE hits.
                case (opcode)
                    OP_ADD: alu_op = 3'b001;
                    OP_SUB: alu_op = 3'b010;
                    OP_AND: alu_op = 3'b011;
                    OP_OR : alu_op = 3'b100;
                    OP_XOR: alu_op = 3'b101;
                    OP_SHL: alu_op = 3'b110;
                    OP_LDA: alu_op = 3'b111;   // PASS B (RAM data)
                    OP_LDI: begin alu_op = 3'b111; alu_b_sel = 1'b1; end
                    OP_IN : alu_op = 3'b000;   // ACC source is switch
                    default: alu_op = 3'b000;
                endcase
            end

            // ---------------------------------------------------------
            S_EXECUTE: begin
                pc_inc = 1'b1;     // default: advance to next instruction

                case (opcode)
                    OP_NOP: ;       // nothing
                    OP_LDA: begin
                        alu_op   = 3'b111;
                        acc_load = 1'b1;
                        flag_en  = 1'b1;
                    end
                    OP_STA: begin
                        ram_we   = 1'b1;
                    end
                    OP_ADD: begin
                        alu_op   = 3'b001;
                        acc_load = 1'b1;
                        flag_en  = 1'b1;
                    end
                    OP_SUB: begin
                        alu_op   = 3'b010;
                        acc_load = 1'b1;
                        flag_en  = 1'b1;
                    end
                    OP_AND: begin
                        alu_op   = 3'b011;
                        acc_load = 1'b1;
                        flag_en  = 1'b1;
                    end
                    OP_OR: begin
                        alu_op   = 3'b100;
                        acc_load = 1'b1;
                        flag_en  = 1'b1;
                    end
                    OP_XOR: begin
                        alu_op   = 3'b101;
                        acc_load = 1'b1;
                        flag_en  = 1'b1;
                    end
                    OP_JMP: begin
                        pc_inc  = 1'b0;
                        pc_load = 1'b1;
                    end
                    OP_JZ: begin
                        if (flag_z) begin
                            pc_inc  = 1'b0;
                            pc_load = 1'b1;
                        end
                    end
                    OP_JC: begin
                        if (flag_c) begin
                            pc_inc  = 1'b0;
                            pc_load = 1'b1;
                        end
                    end
                    OP_LDI: begin
                        alu_op    = 3'b111;
                        alu_b_sel = 1'b1;
                        acc_load  = 1'b1;
                        flag_en   = 1'b1;
                    end
                    OP_OUT: begin
                        out_en = 1'b1;
                    end
                    OP_IN: begin
                        acc_src_sel = 1'b1;
                        acc_load    = 1'b1;
                        flag_en     = 1'b1;
                    end
                    OP_SHL: begin
                        alu_op   = 3'b110;
                        acc_load = 1'b1;
                        flag_en  = 1'b1;
                    end
                    OP_HLT: begin
                        pc_inc = 1'b0;          // freeze
                    end
                    default: ;
                endcase
            end

            // ---------------------------------------------------------
            S_HALT: begin
                halted = 1'b1;                  // light up LED, freeze CPU
            end
        endcase
    end

endmodule
