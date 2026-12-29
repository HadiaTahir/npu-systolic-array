module tb_processing_element;

    logic clk, rst, clear;
    logic signed [7:0] a_in, b_in, a_out, b_out;
    logic a_valid_in, b_valid_in, a_valid_out, b_valid_out;
    logic signed [31:0] acc;
    int errors = 0;

    processing_element dut (.*);

    initial clk = 0;
    always #5 clk <= ~clk;

    // After one clock: check the accumulator and that inputs were forwarded.
    task automatic step(input logic c, input logic av, input logic bv,
                        input logic signed [7:0] x, input logic signed [7:0] y,
                        input int want, input string name);
        automatic logic ok;
        rst = 0; clear = c; a_valid_in = av; b_valid_in = bv; a_in = x; b_in = y;
        #1;
        if (name != "5 x 3" && a_out === x && b_out === y) begin
            errors++; $display("FAIL %s: forwarding is not registered", name);
        end
        @(negedge clk);
        ok = acc === want && a_out === x && b_out === y &&
             a_valid_out === av && b_valid_out === bv;
        if (!ok) errors++;
        $display("%s %s: acc = %0d (expected %0d), forwarded a=%0d b=%0d", ok ? "PASS" : "FAIL",
                 name, acc, want, a_out, b_out);
    endtask

    initial begin
        rst = 1; clear = 0; a_valid_in = 1; b_valid_in = 1; a_in = 9; b_in = 9;
        repeat (2) @(negedge clk);
        if (acc !== 0 || a_out !== 0 || b_out !== 0 || a_valid_out || b_valid_out) begin
            errors++; $display("FAIL reset");
        end else $display("PASS reset clears accumulator and forwarding registers");

        step(0, 1, 1,    5,    3,    15, "5 x 3");
        step(0, 1, 1,    2,    4,    23, "accumulate 2 x 4");
        step(0, 1, 1,   -3,    4,    11, "accumulate -3 x 4");
        step(0, 1, 0,   50,   51,    11, "B invalid: hold");
        step(0, 0, 1,   60,   61,    11, "A invalid: hold");
        step(1, 1, 1,    7,    8,     0, "clear still forwards");
        step(0, 1, 1,   -5,   -6,    30, "-5 x -6");
        step(0, 1, 1, -128, -128, 16414, "accumulate -128 x -128");
        if (errors != 0) $fatal(1, "tb_processing_element FAILED: %0d errors", errors);
        $display("tb_processing_element PASSED");
        $finish;
    end

endmodule
