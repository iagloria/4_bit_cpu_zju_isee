// =============================================================================
// reg4.v  -  4-bit register with synchronous load and async reset
// -----------------------------------------------------------------------------
// Used for ACC and the OUT-port latch.  Load is gated by 'en'.
// =============================================================================
`timescale 1ns/1ps

module reg4 (
    input  wire       clk,
    input  wire       rst_n,    // active-low async reset
    input  wire       en,       // load enable
    input  wire [3:0] d,
    output reg  [3:0] q
);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            q <= 4'b0000;
        else if (en)
            q <= d;
    end

endmodule
