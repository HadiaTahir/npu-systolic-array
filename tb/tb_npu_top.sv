// System test for npu_top. The scoreboard does all result checking against the
// C model; this file only makes stimulus and checks the handshake.
//
// Matrices are always written as whole packed vectors (see tb_systolic_array).
module tb_npu_top;

    typedef logic signed [3:0][3:0][7:0] mat_t;

    logic clk, rst, start;
    mat_t a_matrix, b_matrix;
    logic busy, done, result_valid;
    logic signed [3:0][3:0][31:0] c_matrix;

    npu_top dut (.*);

    logic verbose;
    int accepted, completed, sb_errors;
    scoreboard sb (.*, .errors(sb_errors));

    initial clk = 0;
    always #5 clk <= ~clk;

    int errors = 0, want_completed = 0, want_accepted = 0;

    task automatic tick(input int n = 1);
        repeat (n) @(posedge clk);
        #1;
    endtask

    task automatic require(input logic ok, input string what);
        if (!ok) errors++;
        if (!ok || verbose) $display("%s %s", ok ? "PASS" : "FAIL", what);
    endtask

    function automatic mat_t pack(input int m [0:3][0:3]);
        for (int i = 0; i < 4; i++) for (int j = 0; j < 4; j++) pack[i][j] = 8'(m[i][j]);
    endfunction

    function automatic mat_t fill(input logic signed [7:0] v);
        fill = {16{v}};
    endfunction

    function automatic mat_t random_mat();
        random_mat = {$urandom(), $urandom(), $urandom(), $urandom()};
    endfunction

    // Start one operation; returns just after the accepting edge.
    task automatic launch(input mat_t a, input mat_t b);
        a_matrix = a; b_matrix = b; start = 1; tick(); start = 0;
        want_accepted++; want_completed++;
    endtask

    task automatic wait_done();
        automatic int guard = 0;
        while (!done && guard < 50) begin tick(); guard++; end
        if (!done) begin errors++; $display("FAIL timeout waiting for done"); end
    endtask

    task automatic run(input mat_t a, input mat_t b);
        launch(a, b); wait_done(); tick();
    endtask

    initial begin
        automatic mat_t ha, hb;
        automatic int n_random = 2000;
        automatic logic signed [3:0][3:0][31:0] held;

        if ($test$plusargs("trace")) begin
            $dumpfile("sim/waves/tb_npu_top.vcd");
            $dumpvars(0, tb_npu_top);
        end

        ha = pack('{'{1,2,3,4}, '{5,6,7,8}, '{-1,2,-3,4}, '{2,0,1,-2}});
        hb = pack('{'{1,0,2,-1}, '{2,1,0,3}, '{0,-2,1,2}, '{1,1,-1,0}});

        verbose = 1; start = 0; a_matrix = '0; b_matrix = '0;
        rst = 1; tick(2); rst = 0;
        require(!busy && !done && !result_valid, "idle after reset");

        launch(ha, hb);
        require(busy && !result_valid, "busy after start");
        a_matrix = fill(99); b_matrix = fill(-99);   // operands must be latched
        wait_done();
        require(done && !busy && result_valid, "done handshake");
        held = c_matrix; tick();
        require(!done, "done is a one-cycle pulse");
        tick(10);
        require(result_valid && c_matrix === held, "result held while idle");

        verbose = 0;
        run('0, fill(77));
        run(fill(-128), fill(-128));
        run(fill(127), fill(-128));
        run(ha, pack('{'{1,0,0,0}, '{0,1,0,0}, '{0,0,1,0}, '{0,0,0,1}}));

        // A start while busy must be ignored.
        launch(ha, hb); tick(4);
        a_matrix = fill(3); b_matrix = fill(3); start = 1; tick(3); start = 0;
        wait_done(); tick();

        // Back-to-back: start held high, accepted again in the DONE cycle.
        a_matrix = random_mat(); b_matrix = random_mat(); start = 1;
        for (int n = 0; n < 50; n++) begin
            tick(); want_accepted++; want_completed++;
            a_matrix = random_mat(); b_matrix = random_mat();
            wait_done();
        end
        start = 0; tick();
        require(!busy, "idle after back-to-back run");

        // Reset at every point of an operation, then prove recovery.
        for (int n = 0; n < 13; n++) begin
            launch(random_mat(), random_mat());
            tick(n);
            if (n < 12) want_completed--;     // done is sampled on edge 12
            rst = 1; tick(); rst = 0;
            require(!busy && !done && !result_valid, "reset mid-operation");
            tick(15);
            run(random_mat(), random_mat());
        end

        void'($value$plusargs("n=%d", n_random));
        for (int n = 0; n < n_random; n++) begin
            run(random_mat(), random_mat());
            tick($urandom_range(3));
        end

        tick(20);
        verbose = 1;
        require(accepted == want_accepted, "scoreboard saw every start");
        require(completed == want_completed, "scoreboard compared every result");
        errors += sb_errors;
        $display("tb_npu_top: %0d operations compared with the C model (%0d elements), %0d errors",
                 completed, completed * 16, errors);
        if (errors != 0) $fatal(1, "tb_npu_top FAILED");
        $display("tb_npu_top PASSED");
        $finish;
    end

endmodule
