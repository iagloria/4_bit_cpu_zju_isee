// =============================================================================
// pc.v  -  4-bit Program Counter
// -----------------------------------------------------------------------------
// Control signals (all decoded by the controller):
//   pc_inc  : PC <- PC + 1   (sequential fetch)
//   pc_load : PC <- d        (jump / branch taken)
//   pc_hold : do nothing     (HLT or wait state)
// Priority : load > inc > hold.  Async reset clears PC to 0.
// =============================================================================
`timescale 1ns/1ps

module pc (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       pc_inc,
    input  wire       pc_load,
    input  wire [3:0] d,
    output reg  [3:0] q
);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            q <= 4'b0000;
        else if (pc_load)
            q <= d;
        else if (pc_inc)
            q <= q + 4'b0001;
    end

endmodule
