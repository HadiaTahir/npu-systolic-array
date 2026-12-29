module processing_element (
    input  logic clk,
    input  logic rst,
    input  logic clear,

    input  logic signed [7:0] a_in,
    input  logic signed [7:0] b_in,
    input  logic a_valid_in,
    input  logic b_valid_in,

    output logic signed [7:0] a_out,
    output logic signed [7:0] b_out,
    output logic a_valid_out,
    output logic b_valid_out,

    output logic signed [31:0] acc
);

    logic signed [15:0] a_extended;
    logic signed [15:0] b_extended;
    logic signed [15:0] product;
    logic signed [31:0] product_extended;

    assign a_extended = {{8{a_in[7]}}, a_in};
    assign b_extended = {{8{b_in[7]}}, b_in};

    assign product = a_extended * b_extended;

    assign product_extended = {{16{product[15]}}, product};

    always_ff @(posedge clk) begin
        if (rst) begin
            a_out <= 0;
            b_out <= 0;
            a_valid_out <= 0;
            b_valid_out <= 0;
            acc <= 0;
        end
        else begin
            a_out <= a_in;
            b_out <= b_in;
            a_valid_out <= a_valid_in;
            b_valid_out <= b_valid_in;

            if (clear)
                acc <= 0;
            else if (a_valid_in && b_valid_in)
                acc <= acc + product_extended;
        end
    end

endmodule
