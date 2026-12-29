// Self-checking testbench for systolic_array_4x4.
//
// Timing: the stimulus thread changes scalars just after posedge, the driver
// registers the skewed inputs on negedge, and the DUT samples on posedge.
//
// The driver is an always_ff on purpose. Under Verilator 5.020, a signal that
// an initial block only ever writes element by element never reaches the
// combinational logic in the DUT (docs/results.md; run "make isolate").
module tb_systolic_array;

    logic clk, rst, clear;
    logic signed [3:0][7:0] a_in, b_in;
    logic [3:0] a_valid_in, b_valid_in;
    logic signed [3:0][3:0][31:0] c_out;

    systolic_array_4x4 dut (.*);

    initial clk = 0;
    always #5 clk <= ~clk;

    // ---------------------------------------------------------------- driver
    typedef enum logic [1:0] {IDLE, MATRIX, HOLD} mode_t;
    mode_t mode;             // HOLD: constant operands on every lane
    int    step;             // k+i step of the current matrix
    logic  step_en;          // 0 inserts a bubble (all valids low)
    logic  mask_a, mask_b;   // force one side's valid low
    int A [0:3][0:3];
    int B [0:3][0:3];
    logic signed [7:0] hold_a, hold_b;

    always_ff @(negedge clk) begin
        for (int n = 0; n < 4; n++) begin
            automatic int   k  = step - n;
            automatic logic in = (k >= 0) && (k < 4);
            if (mode == HOLD) begin
                a_in[n] <= hold_a;
                b_in[n] <= hold_b;
                a_valid_in[n] <= 1'b1;
                b_valid_in[n] <= 1'b1;
            end else if (mode == MATRIX && step_en && in) begin
                a_in[n] <= 8'(A[n][k[1:0]]);
                b_in[n] <= 8'(B[k[1:0]][n]);
                a_valid_in[n] <= !mask_a;
                b_valid_in[n] <= !mask_b;
            end else begin
                // Non-zero junk: a DUT that ignores valid must fail.
                a_in[n] <= 8'h5A;
                b_in[n] <= 8'hA5;
                a_valid_in[n] <= 1'b0;
                b_valid_in[n] <= 1'b0;
            end
        end
    end

    // -------------------------------------------------------------- checking
    int exp_c [0:3][0:3];
    int checks = 0, errors = 0;
    logic verbose;   // print every element
    logic quiet;     // print failures only

    task automatic expect_zero();
        for (int i = 0; i < 4; i++) for (int j = 0; j < 4; j++) exp_c[i][j] = 0;
    endtask

    task automatic expect_add_product();
        for (int i = 0; i < 4; i++) for (int j = 0; j < 4; j++)
            for (int k = 0; k < 4; k++) exp_c[i][j] += A[i][k] * B[k][j];
    endtask

    task automatic check(input string name);
        automatic int bad = 0;
        for (int i = 0; i < 4; i++) for (int j = 0; j < 4; j++) begin
            automatic logic ok = $signed(c_out[i][j]) === exp_c[i][j];
            checks++;
            if (!ok) begin bad++; errors++; end
            if (verbose || !ok)
                $display("  %s C[%0d][%0d] = %0d (expected %0d)",
                         ok ? "PASS" : "FAIL", i, j, $signed(c_out[i][j]), exp_c[i][j]);
        end
        if (!quiet || bad != 0)
            $display("%s %s", bad == 0 ? "PASS" : "FAIL", name);
    endtask

    // -------------------------------------------------------------- stimulus
    task automatic tick(input int n = 1);
        repeat (n) @(posedge clk);
        #1;
    endtask

    task automatic pulse_clear();
        clear = 1; tick(); clear = 0;
    endtask

    task automatic send();
        mode = MATRIX;
        for (int s = 0; s < 7; s++) begin
            step = s; step_en = 1; tick();
        end
        mode = IDLE;
    endtask

    // Last product is k+i+j = 9; send() covers steps 0..6, so drain 3 more.
    task automatic drain(); tick(3); endtask

    task automatic run(input string name);
        pulse_clear(); expect_zero(); expect_add_product();
        send(); drain(); check(name);
    endtask

    task automatic fill(input int a, input int b);
        for (int i = 0; i < 4; i++) for (int j = 0; j < 4; j++) begin
            A[i][j] = a; B[i][j] = b;
        end
    endtask

    task automatic load_handoff();
        A = '{'{1,2,3,4}, '{5,6,7,8}, '{-1,2,-3,4}, '{2,0,1,-2}};
        B = '{'{1,0,2,-1}, '{2,1,0,3}, '{0,-2,1,2}, '{1,1,-1,0}};
    endtask

    task automatic randomize_ab();
        for (int i = 0; i < 4; i++) for (int j = 0; j < 4; j++) begin
            A[i][j] = $urandom_range(255) - 128;
            B[i][j] = $urandom_range(255) - 128;
        end
    endtask

    task automatic long_tests();
        quiet = 1;
        for (int n = 0; n < 500; n++) begin randomize_ab(); run("random"); end
        $display("done 500 random matrix pairs");

        // 131072 x 16384 = 2^31, which must wrap to the most negative INT32.
        rst = 1; tick(); rst = 0;
        hold_a = -128; hold_b = -128; mode = HOLD; tick(131072); mode = IDLE;
        checks++;
        if ($signed(c_out[0][0]) !== 32'sh8000_0000) begin
            errors++; $display("FAIL INT32 wraparound: %0d", $signed(c_out[0][0]));
        end
        $display("done INT32 wraparound");
    endtask

    initial begin
        if ($test$plusargs("trace")) begin
            $dumpfile("sim/waves/tb_systolic_array.vcd");
            $dumpvars(0, tb_systolic_array);
        end
        verbose = 0; quiet = 0;
        clear = 0; mode = IDLE; step = 0; step_en = 0; mask_a = 0; mask_b = 0;
        hold_a = 0; hold_b = 0;
        rst = 1; tick(2); rst = 0;
        expect_zero(); check("reset clears accumulators");

        // Literal expected values, independent of expect_add_product().
        load_handoff(); pulse_clear(); send(); drain();
        exp_c = '{'{9,0,1,11}, '{25,0,9,27}, '{7,12,-9,1}, '{0,-4,7,0}};
        verbose = 1; check("handoff matrices (hand-computed values)"); verbose = 0;

        tick(5); check("result holds while inputs are invalid");
        pulse_clear(); expect_zero(); check("clear");

        fill(0, 77);       run("zero operand");
        fill(-128, -128);  run("most negative x most negative");
        fill(127, -128);   run("mixed-sign extremes");
        load_handoff();
        for (int i = 0; i < 4; i++) for (int j = 0; j < 4; j++) B[i][j] = (i == j) ? 1 : 0;
        run("identity");

        // Two products without a clear in between must sum.
        load_handoff(); pulse_clear(); expect_zero();
        expect_add_product(); send(); drain();
        randomize_ab(); expect_add_product(); send(); drain();
        check("repeated accumulation");

        // Only one side valid: nothing may accumulate.
        load_handoff(); pulse_clear(); expect_zero();
        mask_b = 1; send(); drain(); mask_b = 0; check("A valid only");
        mask_a = 1; send(); drain(); mask_a = 0; check("B valid only");

        // Reset in mid-flight must also flush operands inside the pipeline.
        mode = MATRIX;
        for (int s = 0; s < 4; s++) begin step = s; step_en = 1; tick(); end
        mode = IDLE; rst = 1; tick(); rst = 0;
        expect_zero(); drain(); tick(4); check("reset mid-operation");

        // Clear zeroes accumulators but does not stop forwarding.
        load_handoff(); pulse_clear(); mode = MATRIX;
        for (int s = 0; s < 7; s++) begin
            step = s; step_en = 1; clear = (s == 4); tick();
        end
        clear = 0; mode = IDLE; drain();
        // The clear lands on cycle 4: only products with k+i+j > 4 survive.
        expect_zero();
        for (int i = 0; i < 4; i++) for (int j = 0; j < 4; j++)
            for (int k = 0; k < 4; k++)
                if (k + i + j > 4) exp_c[i][j] += A[i][k] * B[k][j];
        check("clear mid-operation keeps forwarding");

        // Waveform runs keep the directed tests only, so the VCD stays small.
        if (!$test$plusargs("trace")) long_tests();

        $display("tb_systolic_array: %0d checks, %0d errors", checks, errors);
        if (errors != 0) $fatal(1, "tb_systolic_array FAILED");
        $display("tb_systolic_array PASSED");
        $finish;
    end

endmodule
