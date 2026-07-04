// =============================================================================
// full_adder.v  -  1-bit Full Adder (gate-level)
// -----------------------------------------------------------------------------
// sum  = a XOR b XOR cin
// cout = (a AND b) OR (cin AND (a XOR b))
// =============================================================================
`timescale 1ns/1ps

module full_adder (
    input  wire a,
    input  wire b,
    input  wire cin,
    output wire sum,
    output wire cout
);

    wire ab_xor;
    wire ab_and;
    wire cin_and;

    xor (ab_xor,  a, b);
    xor (sum,     ab_xor, cin);
    and (ab_and,  a, b);
    and (cin_and, cin, ab_xor);
    or  (cout,    ab_and, cin_and);

endmodule
