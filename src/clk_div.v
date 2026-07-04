// =============================================================================
// clk_div.v  -  Clock divider for FPGA demo (100 MHz -> ~2 Hz observable)
// -----------------------------------------------------------------------------
// DIV_BITS = 25 gives a 100 MHz / 2^26 ≈ 1.5 Hz tick, which is comfortable
// for watching LEDs change.  Drop DIV_BITS to speed up simulation tests, or
// tie the top-level slow_clk straight to the board clock for full-speed runs.
// =============================================================================
`timescale 1ns/1ps

module clk_div #(
    parameter integer DIV_BITS = 25
)(
    input  wire clk_in,
    input  wire rst_n,
    output wire clk_out
);

    reg [DIV_BITS:0] cnt;

    always @(posedge clk_in or negedge rst_n) begin
        if (!rst_n)
            cnt <= 0;
        else
            cnt <= cnt + 1'b1;
    end

    assign clk_out = cnt[DIV_BITS];

endmodule
