module mac_pe (
    input  logic                    clk,
    input  logic                    rst,
    input  logic                    clear,
    input  logic                    enable,
    input  logic signed [7:0]       a,
    input  logic signed [7:0]       b,
    output logic signed [31:0]      acc
);

    logic signed [15:0] a_extended;
    logic signed [15:0] b_extended;

    assign a_extended = {{8{a[7]}}, a};
    assign b_extended = {{8{b[7]}}, b};

    logic signed [15:0] product;
    assign product = a_extended * b_extended;

    logic signed [31:0] product_extended;
    assign product_extended = {{16{product[15]}}, product};

    always_ff @(posedge clk) begin
        if (rst)
            acc <= 32'sd0;
        else if (clear)
            acc <= 32'sd0;
        else if (enable)
            acc <= acc + product_extended;
    end

endmodule
