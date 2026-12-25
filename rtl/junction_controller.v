// junction_controller.v
// Reusable Moore FSM for one junction.
// ped_button is a one-clock request pulse; the request is held until served.
// Each controller waits for its wave_permit before starting NS green.
module junction_controller #(
    parameter COUNTER_WIDTH = 16,
    parameter GREEN_TIME    = 10,
    parameter YELLOW_TIME   = 3,
    parameter RED_TIME      = 2,
    parameter PED_TIME        = 6,
    parameter MIN_GREEN_TIME  = 5,
    parameter MAX_GREEN_TIME  = 20
)(
    input  wire clk,
    input  wire rst,                 // synchronous, active-high
    input  wire emergency,
    input  wire ped_button,
    input  wire ped_grant,
    input  wire wave_permit,
    input  wire wave_hold,
    input  wire [2:0] traffic_density,
    output reg  ped_req,
    output reg  ped_service_done,
    output reg  ped_walk,
    output reg  ns_green_start,
    output wire wave_waiting,
    output reg [COUNTER_WIDTH-1:0] adaptive_green_time,
    output reg [2:0] sampled_density,
    output reg  ns_g,
    output reg  ns_y,
    output reg  ns_r,
    output reg  ew_g,
    output reg  ew_y,
    output reg  ew_r,
    output reg [3:0] state
);

    localparam [3:0] ST_ALL_RED_TO_NS = 4'd0;
    localparam [3:0] ST_NS_GREEN      = 4'd1;
    localparam [3:0] ST_NS_YELLOW     = 4'd2;
    localparam [3:0] ST_ALL_RED_TO_EW = 4'd3;
    localparam [3:0] ST_EW_GREEN      = 4'd4;
    localparam [3:0] ST_EW_YELLOW     = 4'd5;
    localparam [3:0] ST_PED_SERVICE   = 4'd6;
    localparam [3:0] ST_EMERGENCY_RED = 4'd7;
    localparam [3:0] ST_WAIT_WAVE     = 4'd8;

    reg [3:0] next_state;
    reg ped_pending;
    reg ped_return_to_ew;
    reg [COUNTER_WIDTH-1:0] phase_target;

    // Convert the 3-bit density level (0..7) into a bounded green time.
    // Density 2 represents the junction's configured base GREEN_TIME.
    function [COUNTER_WIDTH-1:0] calculate_green_time;
        input [2:0] density;
        integer calculated;
        integer base_time;
        begin
            base_time = GREEN_TIME;
            if (density <= 3'd2) begin
                calculated = MIN_GREEN_TIME +
                    ((density * (base_time - MIN_GREEN_TIME)) / 2);
            end
            else begin
                calculated = base_time +
                    (((density - 2) * (MAX_GREEN_TIME - base_time)) / 5);
            end

            if (calculated < MIN_GREEN_TIME)
                calculated = MIN_GREEN_TIME;
            if (calculated > MAX_GREEN_TIME)
                calculated = MAX_GREEN_TIME;

            calculate_green_time = calculated;
        end
    endfunction

    wire timer_start;
    wire timer_done;
    wire timer_busy;
    wire [COUNTER_WIDTH-1:0] timer_count;

    // During an active green-wave transaction, keep this junction at the
    // synchronization point until the scheduled NS green start is consumed.
    assign wave_waiting = (state == ST_WAIT_WAVE) &&
                          (!(ped_pending && ped_grant) || wave_hold);

    always @(*) begin
        phase_target = RED_TIME;
        case (state)
            ST_NS_GREEN:      phase_target = adaptive_green_time;
            ST_NS_YELLOW:     phase_target = YELLOW_TIME;
            ST_ALL_RED_TO_EW: phase_target = RED_TIME;
            ST_EW_GREEN:      phase_target = adaptive_green_time;
            ST_EW_YELLOW:     phase_target = YELLOW_TIME;
            ST_ALL_RED_TO_NS: phase_target = RED_TIME;
            ST_PED_SERVICE:   phase_target = PED_TIME;
            ST_EMERGENCY_RED: phase_target = RED_TIME;
            ST_WAIT_WAVE:     phase_target = RED_TIME;
            default:          phase_target = RED_TIME;
        endcase
    end

    assign timer_start = !emergency &&
                         (state != ST_EMERGENCY_RED) &&
                         (state != ST_WAIT_WAVE) &&
                         !timer_busy && !timer_done;

    generic_timer #(
        .COUNTER_WIDTH(COUNTER_WIDTH)
    ) phase_timer (
        .clk(clk),
        .rst(rst),
        .clear(emergency),
        .start(timer_start),
        .count_target(phase_target),
        .done(timer_done),
        .busy(timer_busy),
        .count(timer_count)
    );

    always @(*) begin
        next_state = ST_ALL_RED_TO_NS;
        case (state)
            ST_ALL_RED_TO_NS: begin
                if (timer_done) begin
                    if (ped_pending && ped_grant)
                        next_state = ST_PED_SERVICE;
                    else
                        next_state = ST_WAIT_WAVE;
                end
                else
                    next_state = ST_ALL_RED_TO_NS;
            end

            ST_WAIT_WAVE: begin
                // A valid wave permit takes priority so the measured NS
                // start offset is not disturbed by a new pedestrian grant.
                if (wave_permit)
                    next_state = ST_NS_GREEN;
                else if (ped_pending && ped_grant && !wave_hold)
                    next_state = ST_PED_SERVICE;
                else
                    next_state = ST_WAIT_WAVE;
            end

            ST_NS_GREEN: begin
                if (timer_done) next_state = ST_NS_YELLOW;
                else            next_state = ST_NS_GREEN;
            end

            ST_NS_YELLOW: begin
                if (timer_done) next_state = ST_ALL_RED_TO_EW;
                else            next_state = ST_NS_YELLOW;
            end

            ST_ALL_RED_TO_EW: begin
                if (timer_done) begin
                    if (ped_pending && ped_grant)
                        next_state = ST_PED_SERVICE;
                    else
                        next_state = ST_EW_GREEN;
                end
                else
                    next_state = ST_ALL_RED_TO_EW;
            end

            ST_EW_GREEN: begin
                if (timer_done) next_state = ST_EW_YELLOW;
                else            next_state = ST_EW_GREEN;
            end

            ST_EW_YELLOW: begin
                if (timer_done) next_state = ST_ALL_RED_TO_NS;
                else            next_state = ST_EW_YELLOW;
            end

            ST_PED_SERVICE: begin
                if (timer_done) begin
                    if (ped_return_to_ew)
                        next_state = ST_EW_GREEN;
                    else
                        next_state = ST_WAIT_WAVE;
                end
                else
                    next_state = ST_PED_SERVICE;
            end

            ST_EMERGENCY_RED: begin
                if (emergency)
                    next_state = ST_EMERGENCY_RED;
                else
                    next_state = ST_ALL_RED_TO_NS;
            end

            default: next_state = ST_ALL_RED_TO_NS;
        endcase
    end

    always @(posedge clk) begin
        if (rst) begin
            state              <= ST_ALL_RED_TO_NS;
            adaptive_green_time <= GREEN_TIME;
            sampled_density     <= 3'd2;
            ped_pending        <= 1'b0;
            ped_return_to_ew <= 1'b0;
            ped_req          <= 1'b0;
            ns_green_start   <= 1'b0;
        end
        else if (emergency) begin
            state          <= ST_EMERGENCY_RED;
            ns_green_start <= 1'b0;
            // Keep old requests and capture a new request during emergency.
            if (ped_button) begin
                ped_pending <= 1'b1;
                ped_req     <= 1'b1;
            end
            else begin
                ped_req <= ped_pending;
            end
        end
        else begin
            state          <= next_state;
            ns_green_start <= (next_state == ST_NS_GREEN) &&
                              (state != ST_NS_GREEN);

            // Sample density once when entering either green phase. Changes
            // during an active green are intentionally used in the next phase.
            if (((next_state == ST_NS_GREEN) && (state != ST_NS_GREEN)) ||
                ((next_state == ST_EW_GREEN) && (state != ST_EW_GREEN))) begin
                sampled_density      <= traffic_density;
                adaptive_green_time <= calculate_green_time(traffic_density);
            end

            if (ped_button) begin
                ped_pending <= 1'b1;
                ped_req     <= 1'b1;
            end
            else if ((state == ST_PED_SERVICE) && timer_done) begin
                ped_pending <= 1'b0;
                ped_req     <= 1'b0;
            end
            else begin
                ped_req <= ped_pending;
            end

            if (((state == ST_ALL_RED_TO_EW) && timer_done &&
                 ped_pending && ped_grant))
                ped_return_to_ew <= 1'b1;
            else if (((state == ST_ALL_RED_TO_NS) && timer_done &&
                      ped_pending && ped_grant) ||
                     ((state == ST_WAIT_WAVE) && ped_pending && ped_grant))
                ped_return_to_ew <= 1'b0;
        end
    end

    // Moore outputs: all vehicle lights default to red.
    always @(*) begin
        ns_g = 1'b0;
        ns_y = 1'b0;
        ns_r = 1'b1;
        ew_g = 1'b0;
        ew_y = 1'b0;
        ew_r = 1'b1;
        ped_walk = 1'b0;
        ped_service_done = 1'b0;

        case (state)
            ST_NS_GREEN: begin
                ns_g = 1'b1;
                ew_r = 1'b1;
            end
            ST_NS_YELLOW: begin
                ns_y = 1'b1;
                ew_r = 1'b1;
            end
            ST_ALL_RED_TO_EW: begin
                ns_r = 1'b1;
                ew_r = 1'b1;
            end
            ST_EW_GREEN: begin
                ns_r = 1'b1;
                ew_g = 1'b1;
            end
            ST_EW_YELLOW: begin
                ns_r = 1'b1;
                ew_y = 1'b1;
            end
            ST_ALL_RED_TO_NS: begin
                ns_r = 1'b1;
                ew_r = 1'b1;
            end
            ST_PED_SERVICE: begin
                ns_r = 1'b1;
                ew_r = 1'b1;
                ped_walk = 1'b1;
                ped_service_done = timer_done;
            end
            ST_EMERGENCY_RED: begin
                ns_r = 1'b1;
                ew_r = 1'b1;
            end
            ST_WAIT_WAVE: begin
                ns_r = 1'b1;
                ew_r = 1'b1;
            end
            default: begin
                ns_r = 1'b1;
                ew_r = 1'b1;
            end
        endcase
    end

endmodule

