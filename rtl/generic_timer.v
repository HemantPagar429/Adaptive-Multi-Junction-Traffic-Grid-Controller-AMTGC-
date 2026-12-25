// generic_timer.v
// Independent reusable timer.
// count_target = 0 is treated as a one-cycle interval.
// done is a one-clock-cycle pulse after the programmed interval.
module generic_timer #(
    parameter COUNTER_WIDTH = 16
)(
    input  wire                     clk,
    input  wire                     rst,          // synchronous, active-high
    input  wire                     clear,        // abort current count
    input  wire                     start,
    input  wire [COUNTER_WIDTH-1:0]  count_target,
    output reg                      done,
    output reg                      busy,
    output reg  [COUNTER_WIDTH-1:0]  count
);

    reg [COUNTER_WIDTH-1:0] target_reg;

    always @(posedge clk) begin
        if (rst) begin
            count      <= {COUNTER_WIDTH{1'b0}};
            target_reg <= {{(COUNTER_WIDTH-1){1'b0}}, 1'b1};
            busy       <= 1'b0;
            done       <= 1'b0;
        end
        else if (clear) begin
            count <= {COUNTER_WIDTH{1'b0}};
            busy  <= 1'b0;
            done  <= 1'b0;
        end
        else begin
            // done is a one-cycle pulse unless a new timer is started.
            done <= 1'b0;

            if (!busy) begin
                if (start) begin
                    count <= {COUNTER_WIDTH{1'b0}};
                    if (count_target == {COUNTER_WIDTH{1'b0}})
                        target_reg <= {{(COUNTER_WIDTH-1){1'b0}}, 1'b1};
                    else
                        target_reg <= count_target;
                    busy <= 1'b1;
                end
            end
            else begin
                if (count == (target_reg - {{(COUNTER_WIDTH-1){1'b0}}, 1'b1})) begin
                    count <= {COUNTER_WIDTH{1'b0}};
                    busy  <= 1'b0;
                    done  <= 1'b1;
                end
                else begin
                    count <= count + {{(COUNTER_WIDTH-1){1'b0}}, 1'b1};
                end
            end
        end
    end

endmodule

