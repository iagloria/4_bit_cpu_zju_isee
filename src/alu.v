// =============================================================================
// alu.v  -  4-bit Arithmetic-Logic Unit
// -----------------------------------------------------------------------------
// op  | function
// ----+----------
// 000 | PASS A   (used by LDI / IN / OUT, just forwards A)
// 001 | A + B    (ADD)
// 010 | A - B    (SUB)
// 011 | A & B    (AND)
// 100 | A | B    (OR)
// 101 | A ^ B    (XOR)
// 110 | A << 1   (SHL)
// 111 | PASS B   (used by LDA, forwards memory data)
//
// Flags:
//   zero  = (y == 4'b0000)
//   carry = adder cout (only meaningful for ADD/SUB/SHL)
// =============================================================================
`timescale 1ns/1ps

module alu (
    input  wire [3:0] a,
    input  wire [3:0] b,
    input  wire [2:0] op,
    output wire [3:0] y,
    output wire       zero,
    output wire       carry
);

    // ---- arithmetic core: shared 4-bit adder/subtractor ---------------------
    wire [3:0] sum;
    wire       sum_cout;
    wire       sub_ctrl = (op == 3'b010);   // 1 only for SUB
    adder4 u_add (.a(a), .b(b), .sub(sub_ctrl), .y(sum), .cout(sum_cout));

    // ---- logic results ------------------------------------------------------
    wire [3:0] and_r;
    wire [3:0] or_r;
    wire [3:0] xor_r;
    wire [3:0] shl_r;

    assign and_r = a & b;
    assign or_r  = a | b;
    assign xor_r = a ^ b;
    assign shl_r = {a[2:0], 1'b0};

    // ---- 8-to-1 result mux (built from behavioral case for clarity) --------
    reg  [3:0] y_r;
    reg        c_r;

    always @(*) begin
        case (op)
            3'b000: begin y_r = a;     c_r = 1'b0;      end // PASS A
            3'b001: begin y_r = sum;   c_r = sum_cout;  end // ADD
            3'b010: begin y_r = sum;   c_r = sum_cout;  end // SUB
            3'b011: begin y_r = and_r; c_r = 1'b0;      end // AND
            3'b100: begin y_r = or_r;  c_r = 1'b0;      end // OR
            3'b101: begin y_r = xor_r; c_r = 1'b0;      end // XOR
            3'b110: begin y_r = shl_r; c_r = a[3];      end // SHL  (carry = MSB)
            3'b111: begin y_r = b;     c_r = 1'b0;      end // PASS B
            default:begin y_r = 4'b0;  c_r = 1'b0;      end
        endcase
    end

    assign y     = y_r;
    assign carry = c_r;
    assign zero  = ~(y_r[0] | y_r[1] | y_r[2] | y_r[3]);

endmodule
