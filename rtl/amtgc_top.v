// amtgc_top.v
// Integrated two-junction AMTGC top level.
module amtgc_top #(
    parameter COUNTER_WIDTH = 16,
    parameter A_GREEN_TIME  = 10,
    parameter B_GREEN_TIME  = 8,
    parameter YELLOW_TIME   = 3,
    parameter RED_TIME      = 2,
    parameter PED_TIME      = 6,
    parameter MIN_GREEN_TIME = 5,
    parameter MAX_GREEN_TIME = 20,
    parameter WAVE_DELAY    = 4
)(
    input  wire clk,
    input  wire rst,                 // synchronous, active-high
    input  wire emergency_override,
    input  wire ped_button_a,
    input  wire ped_button_b,
    input  wire [2:0] traffic_density_a,
    input  wire [2:0] traffic_density_b,

    output wire ns_g_a,
    output wire ns_y_a,
    output wire ns_r_a,
    output wire ew_g_a,
    output wire ew_y_a,
    output wire ew_r_a,
    output wire ns_g_b,
    output wire ns_y_b,
    output wire ns_r_b,
    output wire ew_g_b,
    output wire ew_y_b,
    output wire ew_r_b,

    output wire ped_walk_a,
    output wire ped_walk_b,
    output wire ped_req_a,
    output wire ped_req_b,
    output wire ped_grant_a,
    output wire ped_grant_b,
    output wire ped_done_a,
    output wire ped_done_b,

    output wire ns_green_start_a,
    output wire ns_green_start_b,
    output wire wave_waiting_b,
    output wire wave_permit_b,
    output wire wave_timer_done,
    output wire [3:0] state_a,
    output wire [3:0] state_b,
    output wire [COUNTER_WIDTH-1:0] adaptive_green_time_a,
    output wire [COUNTER_WIDTH-1:0] adaptive_green_time_b,
    output wire [2:0] sampled_density_a,
    output wire [2:0] sampled_density_b
);

    // WAVE_DELAY is measured from A's NS-start event to B's NS-start event.
    // With this timer's start/finish handshaking and the B FSM sampling edge,
    // the timer target is WAVE_DELAY-2. Require WAVE_DELAY >= 3.
    localparam [COUNTER_WIDTH-1:0] WAVE_TIMER_TARGET = WAVE_DELAY - 2;

    wire wave_timer_start;
    wire wave_timer_busy;
    wire [COUNTER_WIDTH-1:0] wave_timer_count;
    reg wave_permit_pending;
    reg wave_cycle_active;

    wire unused_a_wave_waiting;

    junction_controller #(
        .COUNTER_WIDTH(COUNTER_WIDTH),
        .GREEN_TIME(A_GREEN_TIME),
        .YELLOW_TIME(YELLOW_TIME),
        .RED_TIME(RED_TIME),
        .PED_TIME(PED_TIME),
        .MIN_GREEN_TIME(MIN_GREEN_TIME),
        .MAX_GREEN_TIME(MAX_GREEN_TIME)
    ) u_ja (
        .clk(clk),
        .rst(rst),
        .emergency(emergency_override),
        .ped_button(ped_button_a),
        .ped_grant(ped_grant_a),
        .wave_permit(wave_waiting_b),
        .wave_hold(1'b0),
        .traffic_density(traffic_density_a),
        .ped_req(ped_req_a),
        .ped_service_done(ped_done_a),
        .ped_walk(ped_walk_a),
        .ns_green_start(ns_green_start_a),
        .wave_waiting(unused_a_wave_waiting),
        .adaptive_green_time(adaptive_green_time_a),
        .sampled_density(sampled_density_a),
        .ns_g(ns_g_a),
        .ns_y(ns_y_a),
        .ns_r(ns_r_a),
        .ew_g(ew_g_a),
        .ew_y(ew_y_a),
        .ew_r(ew_r_a),
        .state(state_a)
    );

    junction_controller #(
        .COUNTER_WIDTH(COUNTER_WIDTH),
        .GREEN_TIME(B_GREEN_TIME),
        .YELLOW_TIME(YELLOW_TIME),
        .RED_TIME(RED_TIME),
        .PED_TIME(PED_TIME),
        .MIN_GREEN_TIME(MIN_GREEN_TIME),
        .MAX_GREEN_TIME(MAX_GREEN_TIME)
    ) u_jb (
        .clk(clk),
        .rst(rst),
        .emergency(emergency_override),
        .ped_button(ped_button_b),
        .ped_grant(ped_grant_b),
        .wave_permit(wave_permit_b),
        .wave_hold(wave_cycle_active),
        .traffic_density(traffic_density_b),
        .ped_req(ped_req_b),
        .ped_service_done(ped_done_b),
        .ped_walk(ped_walk_b),
        .ns_green_start(ns_green_start_b),
        .wave_waiting(wave_waiting_b),
        .adaptive_green_time(adaptive_green_time_b),
        .sampled_density(sampled_density_b),
        .ns_g(ns_g_b),
        .ns_y(ns_y_b),
        .ns_r(ns_r_b),
        .ew_g(ew_g_b),
        .ew_y(ew_y_b),
        .ew_r(ew_r_b),
        .state(state_b)
    );

    ped_arbiter u_ped_arbiter (
        .clk(clk),
        .rst(rst),
        .req_a(ped_req_a),
        .req_b(ped_req_b),
        .grant_a(ped_grant_a),
        .grant_b(ped_grant_b)
    );

    assign wave_timer_start = ns_green_start_a &&
                              !wave_timer_busy &&
                              !wave_timer_done;

    generic_timer #(
        .COUNTER_WIDTH(COUNTER_WIDTH)
    ) u_green_wave_timer (
        .clk(clk),
        .rst(rst),
        .clear(emergency_override),
        .start(wave_timer_start),
        .count_target(WAVE_TIMER_TARGET),
        .done(wave_timer_done),
        .busy(wave_timer_busy),
        .count(wave_timer_count)
    );

    // Hold the permit until Junction B consumes it. This avoids losing a
    // delayed start if B is still completing a pedestrian or traffic phase.
    assign wave_permit_b = wave_permit_pending | wave_timer_done;

    always @(posedge clk) begin
        if (rst || emergency_override) begin
            wave_permit_pending <= 1'b0;
            wave_cycle_active  <= 1'b0;
        end
        else begin
            // Lock Junction B at its safe synchronization point from the
            // A-start event until B consumes the delayed green-wave permit.
            if (ns_green_start_a)
                wave_cycle_active <= 1'b1;
            if (ns_green_start_b)
                wave_cycle_active <= 1'b0;

            if (wave_timer_done)
                wave_permit_pending <= 1'b1;
            if (ns_green_start_b)
                wave_permit_pending <= 1'b0;
        end
    end

endmodule

