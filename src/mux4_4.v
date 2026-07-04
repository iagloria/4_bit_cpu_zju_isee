// =============================================================================
// mux4_4.v  -  4-bit 4-to-1 Multiplexer
// -----------------------------------------------------------------------------
// sel = 00 -> d0 ; 01 -> d1 ; 10 -> d2 ; 11 -> d3
// Built from three 2-to-1 muxes (structural).
// =============================================================================
`timescale 1ns/1ps

module mux4_4 (
    input  wire [3:0] d0,
    input  wire [3:0] d1,
    input  wire [3:0] d2,
    input  wire [3:0] d3,
    input  wire [1:0] sel,
    output wire [3:0] y
);

    wire [3:0] lo;   // selects between d0 and d1
    wire [3:0] hi;   // selects between d2 and d3

    mux2_4 u_lo (.d0(d0), .d1(d1), .sel(sel[0]), .y(lo));
    mux2_4 u_hi (.d0(d2), .d1(d3), .sel(sel[0]), .y(hi));
    mux2_4 u_y  (.d0(lo), .d1(hi), .sel(sel[1]), .y(y));

endmodule
