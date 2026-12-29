module tb_mac_pe;

    logic clk, rst, clear, enable;
    logic signed [7:0] a, b;
    logic signed [31:0] acc;
    int errors = 0;

    mac_pe dut (.*);

    initial clk = 0;
    always #5 clk <= ~clk;

    // Drive on negedge, sample on the next negedge.
    task automatic step(input logic r, input logic c, input logic e,
                        input logic signed [7:0] x, input logic signed [7:0] y,
                        input int want, input string name);
        rst = r; clear = c; enable = e; a = x; b = y;
        @(negedge clk);
        if (acc !== want) errors++;
        $display("%s %s: acc = %0d (expected %0d)", acc === want ? "PASS" : "FAIL", name, acc, want);
    endtask

    initial begin
        rst = 1; clear = 0; enable = 0; a = 0; b = 0;
        @(negedge clk);
        step(1, 0, 1,    9,    9,     0, "reset beats enable");
        step(0, 0, 1,    5,    3,    15, "5 x 3");
        step(0, 0, 1,    2,    4,    23, "accumulate 2 x 4");
        step(0, 0, 1,   -3,    4,    11, "accumulate -3 x 4");
        step(0, 0, 0,  100,  100,    11, "hold when disabled");
        step(0, 1, 1,    7,    7,     0, "clear beats enable");
        step(0, 0, 1,   -5,   -6,    30, "-5 x -6");
        step(0, 1, 0,    0,    0,     0, "clear");
        step(0, 0, 1, -128, -128, 16384, "-128 x -128");
        step(0, 0, 1,  127, -128,   128, "accumulate 127 x -128");
        if (errors != 0) $fatal(1, "tb_mac_pe FAILED: %0d errors", errors);
        $display("tb_mac_pe PASSED");
        $finish;
    end

endmodule
