// =============================================================================
// tb_cpu.v  -  CPU integration testbench
// -----------------------------------------------------------------------------
// Drives the CPU with a fast clock and watches the demo program in rom.v
// run to HLT.  Dumps PC / IR / ACC / OUT every clock so you can read the
// trace.  Asserts that OUT-port becomes 8 (= 5 + 3) before halting.
//
// Compile (iverilog) :
//   iverilog -o tb_cpu.out src/*.v sim/tb_cpu.v
//   vvp tb_cpu.out
// In Vivado simulator: set tb_cpu as simulation top.
// =============================================================================
`timescale 1ns/1ps

module tb_cpu;

    reg        clk = 0;
    reg        rst_n = 0;
    reg  [3:0] sw_in = 4'h0;
    wire [3:0] out_port;
    wire [3:0] pc_dbg;
    wire [7:0] ir_dbg;
    wire [3:0] acc_dbg;
    wire       z_dbg, c_dbg, halted;

    cpu dut (
        .clk     (clk),
        .rst_n   (rst_n),
        .sw_in   (sw_in),
        .out_port(out_port),
        .pc_dbg  (pc_dbg),
        .ir_dbg  (ir_dbg),
        .acc_dbg (acc_dbg),
        .z_dbg   (z_dbg),
        .c_dbg   (c_dbg),
        .halted  (halted)
    );

    // 100 MHz clock
    always #5 clk = ~clk;

    integer cycle = 0;
    reg     saw_eight = 0;

    initial begin
        $dumpfile("tb_cpu.vcd");
        $dumpvars(0, tb_cpu);

        $display("cycle | PC  IR  | ACC Z C | OUT | halted");
        $display("------+---------+---------+-----+-------");

        // Apply reset for a few cycles
        rst_n = 0;
        repeat (4) @(posedge clk);
        rst_n = 1;

        // Run for 200 cycles or until halted
        while (!halted && cycle < 200) begin
            @(posedge clk);
            cycle = cycle + 1;
            $display("%4d  |  %h  %h |  %h  %b %b |  %h  |   %b",
                     cycle, pc_dbg, ir_dbg, acc_dbg, z_dbg, c_dbg, out_port, halted);
            if (out_port == 4'h8) saw_eight = 1;
        end

        $display("");
        if (halted) $display("CPU halted normally at cycle %0d.", cycle);
        else        $display("ERROR: CPU did not halt within 200 cycles!");

        if (saw_eight) $display("[PASS] OUT-port reached 8 (5 + 3 verified).");
        else           $display("[FAIL] OUT-port never reached 8.");

        $finish;
    end

endmodule
