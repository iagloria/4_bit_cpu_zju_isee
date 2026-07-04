// =============================================================================
// flags.v  -  Z / C flag register
// -----------------------------------------------------------------------------
// Latches the ALU flag outputs when 'flag_en' is asserted (only during
// ALU-result-producing instructions: ADD/SUB/AND/OR/XOR/SHL/LDI/LDA/IN).
// =============================================================================
`timescale 1ns/1ps

module flags (
    input  wire clk,
    input  wire rst_n,
    input  wire flag_en,
    input  wire z_in,
    input  wire c_in,
    output reg  z,
    output reg  c
);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            z <= 1'b0;
            c <= 1'b0;
        end else if (flag_en) begin
            z <= z_in;
            c <= c_in;
        end
    end

endmodule
