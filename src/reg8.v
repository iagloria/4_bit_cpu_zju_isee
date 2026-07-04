// =============================================================================
// reg8.v  -  8-bit register with synchronous load and async reset
// -----------------------------------------------------------------------------
// Used for IR (Instruction Register).  Holds the full 8-bit instruction word.
// =============================================================================
`timescale 1ns/1ps

module reg8 (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       en,
    input  wire [7:0] d,
    output reg  [7:0] q
);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            q <= 8'h00;
        else if (en)
            q <= d;
    end

endmodule
