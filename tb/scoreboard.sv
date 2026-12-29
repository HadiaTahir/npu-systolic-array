// Passive checker. It watches npu_top's ports, asks the C model for the answer
// whenever a start is accepted, and compares all 16 outputs on 'done'.
module scoreboard
    import dpi_interface::*;
(
    input logic clk,
    input logic rst,
    input logic start,
    input logic busy,
    input logic done,
    input logic result_valid,
    input logic signed [3:0][3:0][7:0]  a_matrix,
    input logic signed [3:0][3:0][7:0]  b_matrix,
    input logic signed [3:0][3:0][31:0] c_matrix,
    input logic verbose,

    output int accepted,    // operations started
    output int completed,   // operations compared
    output int errors
);

    // 'done' must be sampled this many edges after the accepting edge.
    localparam int LATENCY = 12;

    int   expected [16];
    logic pending;
    int   age;

    initial begin
        accepted = 0; completed = 0; errors = 0; pending = 0; age = 0;
    end

    always @(posedge clk) begin : monitor
        automatic byte a [16];
        automatic byte b [16];
        automatic int  c [16];
        automatic int  bad = 0;

        if (rst) begin
            pending <= 1'b0;
        end else begin
            age <= age + 1;

            if (done) begin
                if (!pending) begin
                    bad++; $display("FAIL scoreboard: done without a start");
                end else begin
                    if (age != LATENCY) begin
                        bad++; $display("FAIL scoreboard: latency %0d, expected %0d", age, LATENCY);
                    end
                    if (!result_valid) begin
                        bad++; $display("FAIL scoreboard: result_valid low on done");
                    end
                    for (int i = 0; i < 4; i++) for (int j = 0; j < 4; j++) begin
                        automatic logic ok = $signed(c_matrix[i][j]) === expected[i*4+j];
                        if (!ok) bad++;
                        if (verbose || !ok)
                            $display("  %s op %0d C[%0d][%0d] = %0d (C model %0d)",
                                     ok ? "PASS" : "FAIL", completed, i, j,
                                     $signed(c_matrix[i][j]), expected[i*4+j]);
                    end
                end
                completed <= completed + 1;
                pending   <= 1'b0;
            end else if (pending && age > LATENCY) begin
                bad++; $display("FAIL scoreboard: done missing");
                pending <= 1'b0;
            end

            if (start && !busy) begin
                for (int n = 0; n < 16; n++) begin
                    a[n] = a_matrix[n/4][n%4];
                    b[n] = b_matrix[n/4][n%4];
                end
                npu_reference_matmul(a, b, c);
                expected <= c;
                accepted <= accepted + 1;
                pending  <= 1'b1;
                age      <= 1;
            end
        end
        errors <= errors + bad;
    end

endmodule
