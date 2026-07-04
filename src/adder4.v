// =============================================================================
// adder4.v  -  4-bit Ripple-Carry Adder / Subtractor
// -----------------------------------------------------------------------------
// When sub = 0 : y = a + b           , cout / cin chain runs normally.
// When sub = 1 : y = a + (~b) + 1    , i.e. a - b in two's complement.
// =============================================================================
`timescale 1ns/1ps

module adder4 (
    input  wire [3:0] a,
    input  wire [3:0] b,
    input  wire       sub,
    output wire [3:0] y,
    output wire       cout
);

    wire [3:0] b_in;
    wire [3:0] c;

    // XOR-invert b when sub = 1
    xor (b_in[0], b[0], sub);
    xor (b_in[1], b[1], sub);
    xor (b_in[2], b[2], sub);
    xor (b_in[3], b[3], sub);

    full_adder fa0 (.a(a[0]), .b(b_in[0]), .cin(sub),  .sum(y[0]), .cout(c[0]));
    full_adder fa1 (.a(a[1]), .b(b_in[1]), .cin(c[0]), .sum(y[1]), .cout(c[1]));
    full_adder fa2 (.a(a[2]), .b(b_in[2]), .cin(c[1]), .sum(y[2]), .cout(c[2]));
    full_adder fa3 (.a(a[3]), .b(b_in[3]), .cin(c[2]), .sum(y[3]), .cout(c[3]));

    assign cout = c[3];

endmodule
