// ped_arbiter.v
// Round-robin arbiter. It uses only request and grant signals.
// A request is held by the junction until its pedestrian service completes.
// The arbiter detects completion when a previously granted request deasserts.
module ped_arbiter (
    input  wire clk,
    input  wire rst,
    input  wire req_a,
    input  wire req_b,
    output reg  grant_a,
    output reg  grant_b
);
    reg next_priority_a;
    reg grant_a_previous;
    reg grant_b_previous;

    always @(*) begin
        grant_a = 1'b0;
        grant_b = 1'b0;

        case ({req_a, req_b})
            2'b10: grant_a = 1'b1;
            2'b01: grant_b = 1'b1;
            2'b11: begin
                if (next_priority_a)
                    grant_a = 1'b1;
                else
                    grant_b = 1'b1;
            end
            default: begin
                grant_a = 1'b0;
                grant_b = 1'b0;
            end
        endcase
    end

    always @(posedge clk) begin
        if (rst) begin
            next_priority_a  <= 1'b1;
            grant_a_previous <= 1'b0;
            grant_b_previous <= 1'b0;
        end
        else begin
            // Rotate priority after the granted request is withdrawn by
            // its controller, which happens when pedestrian service finishes.
            if (grant_a_previous && !req_a)
                next_priority_a <= 1'b0;
            else if (grant_b_previous && !req_b)
                next_priority_a <= 1'b1;

            grant_a_previous <= grant_a;
            grant_b_previous <= grant_b;
        end
    end
endmodule

