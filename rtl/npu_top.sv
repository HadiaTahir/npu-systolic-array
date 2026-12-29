// 4x4 INT8 matrix-multiply unit: C = A x B.
//
// Present a_matrix and b_matrix with 'start' while 'busy' is low. Operands are
// captured on that edge and may change afterwards. c_matrix is meaningful only
// while 'result_valid' is high. Element [i][j] is row i, column j.
module npu_top (
    input  logic clk,
    input  logic rst,

    input  logic start,
    input  logic signed [3:0][3:0][7:0]  a_matrix,
    input  logic signed [3:0][3:0][7:0]  b_matrix,

    output logic busy,
    output logic done,
    output logic result_valid,
    output logic signed [3:0][3:0][31:0] c_matrix
);

    logic       load, array_clear;
    logic [1:0] skew_index;
    logic [3:0] lane_valid;

    systolic_controller controller (
        .clk          (clk),
        .rst          (rst),
        .start        (start),
        .load         (load),
        .array_clear  (array_clear),
        .skew_index   (skew_index),
        .lane_valid   (lane_valid),
        .busy         (busy),
        .done         (done),
        .result_valid (result_valid)
    );

    logic [3:0][3:0][7:0] a_reg, b_reg;

    always_ff @(posedge clk) begin
        if (rst) begin
            a_reg <= '0;
            b_reg <= '0;
        end else if (load) begin
            a_reg <= a_matrix;
            b_reg <= b_matrix;
        end
    end

    // Input skew: lane i is delayed by i cycles, so it carries k = cycle - i.
    logic signed [3:0][7:0] a_lane, b_lane;

    for (genvar i = 0; i < 4; i++) begin : g_skew
        logic [1:0] k;
        assign k         = skew_index - 2'(i);   // exact while lane_valid[i]
        assign a_lane[i] = lane_valid[i] ? a_reg[i][k] : 8'd0;
        assign b_lane[i] = lane_valid[i] ? b_reg[k][i] : 8'd0;
    end

    systolic_array_4x4 array (
        .clk        (clk),
        .rst        (rst),
        .clear      (array_clear),
        .a_in       (a_lane),
        .b_in       (b_lane),
        .a_valid_in (lane_valid),
        .b_valid_in (lane_valid),
        .c_out      (c_matrix)
    );

endmodule
