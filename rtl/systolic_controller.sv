// Sequences one matrix multiplication through systolic_array_4x4.
//
//   IDLE/DONE --start--> CLEAR --> RUN (10 cycles) --> DONE --> IDLE
//
// The last product reaches PE(3,3) at cycle k+i+j = 3+3+3 = 9, so RUN lasts
// 10 cycles (0..9). 'done' is high for one cycle, 11 cycles after the clock
// edge that accepts 'start'. 'start' is ignored while 'busy' is high.
module systolic_controller (
    input  logic       clk,
    input  logic       rst,
    input  logic       start,

    output logic       load,          // capture operands on this edge
    output logic       array_clear,
    output logic [1:0] skew_index,    // RUN cycle modulo 4, drives the input skew
    output logic [3:0] lane_valid,    // valid for row i of A and column i of B

    output logic       busy,
    output logic       done,          // one-cycle pulse
    output logic       result_valid   // held until the next accepted start
);

    localparam logic [3:0] LAST_CYCLE = 4'd9;

    typedef enum logic [1:0] {IDLE, CLEAR, RUN, DONE} state_t;
    state_t state;
    logic [3:0] cycle;   // 0..9 in RUN

    assign load        = start && !busy;
    assign skew_index  = cycle[1:0];
    assign array_clear = (state == CLEAR);
    assign busy        = (state == CLEAR) || (state == RUN);
    assign done        = (state == DONE);

    always_comb begin
        for (int i = 0; i < 4; i++)
            lane_valid[i] = (state == RUN) && (cycle >= 4'(i)) && (cycle < 4'(i + 4));
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            state        <= IDLE;
            cycle        <= 4'd0;
            result_valid <= 1'b0;
        end else begin
            case (state)
                CLEAR: begin
                    state <= RUN;
                    cycle <= 4'd0;
                end
                RUN: begin
                    if (cycle == LAST_CYCLE) begin
                        state        <= DONE;
                        result_valid <= 1'b1;
                    end else begin
                        cycle <= cycle + 4'd1;
                    end
                end
                default: begin   // IDLE, DONE
                    state <= start ? CLEAR : IDLE;
                    if (start) result_valid <= 1'b0;
                end
            endcase
        end
    end

endmodule
