// Core of the 4x4 bring-up failure. Expected: y = 7. Under Verilator 5.020,
// y stays 0: a signal that an initial block only ever writes piece by piece
// (elements or bit-selects) does not re-evaluate the logic that reads it.
// One whole-vector write anywhere in that block is enough to avoid it.
module array_element_drive;
    logic clk;
    logic [1:0][7:0] x;
    logic [7:0] y, q;

    initial clk = 0;
    always #5 clk <= ~clk;

    assign y = x[1] + x[0];
    always_ff @(posedge clk) q <= y;

    initial begin
`ifdef WHOLE_VECTOR
        x = '0;
`endif
        @(negedge clk);
        for (int i = 0; i < 2; i++) x[i] = 8'(i + 3);
        @(posedge clk); #1;
        $display("y=%0d q=%0d  %s", y, q, y == 7 ? "correct" : "WRONG (expected 7)");
        $finish;
    end
endmodule
