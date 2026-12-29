// 4x4 output-stationary systolic array.
//
// A enters on the left edge and moves right, B enters on the top edge and
// moves down, one register per PE. The caller must skew the inputs:
//   A[i][k] on a_in[i] at cycle k+i,  B[k][j] on b_in[j] at cycle k+j
// so that PE(i,j) sees the matching pair at cycle k+i+j.
//
// c_out[i][j] is the accumulator of PE(i,j). An element select of a packed
// array is unsigned in SystemVerilog, so readers must use $signed(c_out[i][j]).
module systolic_array_4x4 (
    input  logic clk,
    input  logic rst,
    input  logic clear,

    input  logic signed [3:0][7:0] a_in,
    input  logic signed [3:0][7:0] b_in,
    input  logic [3:0] a_valid_in,
    input  logic [3:0] b_valid_in,

    output logic signed [3:0][3:0][31:0] c_out
);

    localparam int N = 4;

    // a_bus[i][j] is the A input of PE(i,j); a_bus[i][N] leaves the right edge.
    // b_bus[i][j] is the B input of PE(i,j); b_bus[N][j] leaves the bottom edge.
    logic [7:0] a_bus       [0:N-1][0:N];
    logic       a_valid_bus [0:N-1][0:N];
    logic [7:0] b_bus       [0:N][0:N-1];
    logic       b_valid_bus [0:N][0:N-1];

    for (genvar i = 0; i < N; i++) begin : g_edge
        assign a_bus[i][0]       = a_in[i];
        assign a_valid_bus[i][0] = a_valid_in[i];
        assign b_bus[0][i]       = b_in[i];
        assign b_valid_bus[0][i] = b_valid_in[i];
    end

    for (genvar i = 0; i < N; i++) begin : g_row
        for (genvar j = 0; j < N; j++) begin : g_col
            processing_element pe (
                .clk         (clk),
                .rst         (rst),
                .clear       (clear),
                .a_in        (a_bus[i][j]),
                .b_in        (b_bus[i][j]),
                .a_valid_in  (a_valid_bus[i][j]),
                .b_valid_in  (b_valid_bus[i][j]),
                .a_out       (a_bus[i][j+1]),
                .b_out       (b_bus[i+1][j]),
                .a_valid_out (a_valid_bus[i][j+1]),
                .b_valid_out (b_valid_bus[i+1][j]),
                .acc         (c_out[i][j])
            );
        end
    end

    // Operands leaving the right and bottom edges are discarded by design.
    logic unused_edges;
    always_comb begin
        unused_edges = 1'b0;
        for (int n = 0; n < N; n++)
            unused_edges ^= ^{a_bus[n][N], a_valid_bus[n][N],
                              b_bus[N][n], b_valid_bus[N][n]};
    end

endmodule
