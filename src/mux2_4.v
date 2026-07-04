// =============================================================================
// mux2_4.v  -  4-bit 2-to-1 Multiplexer (gate-level)
// -----------------------------------------------------------------------------
// y = sel ? d1 : d0
// =============================================================================
`timescale 1ns/1ps

module mux2_4 (
    input  wire [3:0] d0,
    input  wire [3:0] d1,
    input  wire       sel,
    output wire [3:0] y
);

    wire nsel;
    wire [3:0] a0, a1;

    not (nsel, sel);

    and (a0[0], d0[0], nsel);
    and (a0[1], d0[1], nsel);
    and (a0[2], d0[2], nsel);
    and (a0[3], d0[3], nsel);

    and (a1[0], d1[0], sel);
    and (a1[1], d1[1], sel);
    and (a1[2], d1[2], sel);
    and (a1[3], d1[3], sel);

    or  (y[0], a0[0], a1[0]);
    or  (y[1], a0[1], a1[1]);
    or  (y[2], a0[2], a1[2]);
    or  (y[3], a0[3], a1[3]);

endmodule
