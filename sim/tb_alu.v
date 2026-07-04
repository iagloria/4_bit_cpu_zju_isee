// =============================================================================
// tb_alu.v  -  Self-checking ALU testbench
// -----------------------------------------------------------------------------
// Exercises every opcode at a few corner-case inputs.  Prints PASS / FAIL
// counts at end.  Run in Vivado simulator or any iverilog-compatible sim:
//
//   iverilog -o tb_alu.out src/full_adder.v src/adder4.v src/alu.v sim/tb_alu.v
//   vvp tb_alu.out
// =============================================================================
`timescale 1ns/1ps

module tb_alu;

    reg  [3:0] a, b;
    reg  [2:0] op;
    wire [3:0] y;
    wire       zero, carry;

    integer pass = 0;
    integer fail = 0;

    alu dut (.a(a), .b(b), .op(op), .y(y), .zero(zero), .carry(carry));

    task check (input [3:0] exp_y, input exp_z, input exp_c, input [127:0] msg);
        begin
            #1;
            if (y === exp_y && zero === exp_z && carry === exp_c) begin
                pass = pass + 1;
                $display("[PASS] %s  a=%h b=%h op=%b -> y=%h z=%b c=%b",
                         msg, a, b, op, y, zero, carry);
            end else begin
                fail = fail + 1;
                $display("[FAIL] %s  a=%h b=%h op=%b -> y=%h(exp %h) z=%b(exp %b) c=%b(exp %b)",
                         msg, a, b, op, y, exp_y, zero, exp_z, carry, exp_c);
            end
        end
    endtask

    initial begin
        // PASS A
        a=4'h7; b=4'h3; op=3'b000; check(4'h7, 1'b0, 1'b0, "PASS A");
        a=4'h0; b=4'hF; op=3'b000; check(4'h0, 1'b1, 1'b0, "PASS A zero");

        // ADD
        a=4'h5; b=4'h3; op=3'b001; check(4'h8, 1'b0, 1'b0, "ADD 5+3");
        a=4'hF; b=4'h1; op=3'b001; check(4'h0, 1'b1, 1'b1, "ADD F+1 carry");
        a=4'h8; b=4'h8; op=3'b001; check(4'h0, 1'b1, 1'b1, "ADD 8+8");

        // SUB
        a=4'h5; b=4'h3; op=3'b010; check(4'h2, 1'b0, 1'b1, "SUB 5-3");
        a=4'h3; b=4'h5; op=3'b010; check(4'hE, 1'b0, 1'b0, "SUB 3-5 borrow");
        a=4'h7; b=4'h7; op=3'b010; check(4'h0, 1'b1, 1'b1, "SUB equal");

        // AND / OR / XOR
        a=4'hC; b=4'hA; op=3'b011; check(4'h8, 1'b0, 1'b0, "AND");
        a=4'hC; b=4'hA; op=3'b100; check(4'hE, 1'b0, 1'b0, "OR");
        a=4'hC; b=4'hA; op=3'b101; check(4'h6, 1'b0, 1'b0, "XOR");

        // SHL
        a=4'h3; b=4'hX; op=3'b110; check(4'h6, 1'b0, 1'b0, "SHL 3");
        a=4'hC; b=4'hX; op=3'b110; check(4'h8, 1'b0, 1'b1, "SHL C carry-out");
        a=4'h0; b=4'hX; op=3'b110; check(4'h0, 1'b1, 1'b0, "SHL 0");

        // PASS B
        a=4'h0; b=4'h9; op=3'b111; check(4'h9, 1'b0, 1'b0, "PASS B");

        $display("");
        $display("=================================================");
        $display("  ALU TEST DONE :  PASS=%0d   FAIL=%0d", pass, fail);
        $display("=================================================");
        $finish;
    end

endmodule
