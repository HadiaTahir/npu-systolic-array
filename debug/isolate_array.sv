// NxN array wired as systolic_array_4x4 is, used to bring the design up in
// stages (N = 1, 2, 4). The wiring never changes; only the driver does:
//   default       registered driver (always_ff @(negedge clk))
//   +define+ELEMENT_DRIVE  element writes from an initial block
module isolate_array;
    parameter int N = 4;

    logic clk, rst, clear;
    logic [N-1:0][7:0] a_in, b_in;
    logic [N-1:0] v_in;
    logic [7:0]  a_bus [0:N-1][0:N];
    logic [7:0]  b_bus [0:N][0:N-1];
    logic        a_v   [0:N-1][0:N];
    logic        b_v   [0:N][0:N-1];
    logic signed [31:0] c [0:N-1][0:N-1];

    for (genvar i = 0; i < N; i++) begin : g_edge
        assign a_bus[i][0] = a_in[i];
        assign b_bus[0][i] = b_in[i];
        assign a_v[i][0]   = v_in[i];
        assign b_v[0][i]   = v_in[i];
    end
    for (genvar i = 0; i < N; i++) begin : g_row
        for (genvar j = 0; j < N; j++) begin : g_col
            processing_element pe (
                .clk, .rst, .clear,
                .a_in(a_bus[i][j]), .b_in(b_bus[i][j]),
                .a_valid_in(a_v[i][j]), .b_valid_in(b_v[i][j]),
                .a_out(a_bus[i][j+1]), .b_out(b_bus[i+1][j]),
                .a_valid_out(a_v[i][j+1]), .b_valid_out(b_v[i+1][j]),
                .acc(c[i][j]));
        end
    end

    initial clk = 0;
    always #5 clk <= ~clk;

    int A [0:3][0:3] = '{'{1,2,3,4}, '{5,6,7,8}, '{-1,2,-3,4}, '{2,0,1,-2}};
    int B [0:3][0:3] = '{'{1,0,2,-1}, '{2,1,0,3}, '{0,-2,1,2}, '{1,1,-1,0}};
    int step;

    function automatic logic active(input int n);
        active = (step - n >= 0) && (step - n < N);
    endfunction

`ifndef ELEMENT_DRIVE
    always_ff @(negedge clk)
        for (int n = 0; n < N; n++) begin
            v_in[n] <= active(n);
            a_in[n] <= active(n) ? 8'(A[n][2'(step - n)]) : 8'd0;
            b_in[n] <= active(n) ? 8'(B[2'(step - n)][n]) : 8'd0;
        end
`endif

    initial begin
        automatic int bad = 0;
        rst = 1; clear = 0; step = -1;
        repeat (2) @(posedge clk);
        #1 rst = 0; clear = 1; @(posedge clk); #1 clear = 0;
        for (int s = 0; s <= 3 * N; s++) begin
            step = s;
`ifdef ELEMENT_DRIVE
            @(negedge clk);
            for (int n = 0; n < N; n++) begin
                v_in[n] = active(n);
                a_in[n] = active(n) ? 8'(A[n][2'(step - n)]) : 8'd0;
                b_in[n] = active(n) ? 8'(B[2'(step - n)][n]) : 8'd0;
            end
`endif
            @(posedge clk); #1;
        end
        for (int i = 0; i < N; i++) for (int j = 0; j < N; j++) begin
            automatic int want = 0;
            for (int k = 0; k < N; k++) want += A[i][k] * B[k][j];
            if (c[i][j] !== want) bad++;
        end
        $display("%0dx%0d: C00=%0d, %0d of %0d outputs wrong", N, N, c[0][0], bad, N * N);
        $finish;
    end
endmodule
