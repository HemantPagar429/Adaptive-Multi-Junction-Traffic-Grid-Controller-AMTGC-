`timescale 1ns/1ps
// AMTGC Task 5: Unified self-checking integration testbench.
// Uses the Task 4 RTL without intentional RTL changes.
module amtgc_tb;

    reg clk = 1'b0;
    always #5 clk = ~clk;

    reg rst = 1'b1;
    reg emergency_override = 1'b0;
    reg ped_button_a = 1'b0;
    reg ped_button_b = 1'b0;
    reg [2:0] traffic_density_a = 3'd2;
    reg [2:0] traffic_density_b = 3'd2;

    wire ns_g_a, ns_y_a, ns_r_a, ew_g_a, ew_y_a, ew_r_a;
    wire ns_g_b, ns_y_b, ns_r_b, ew_g_b, ew_y_b, ew_r_b;
    wire ped_walk_a, ped_walk_b, ped_req_a, ped_req_b;
    wire ped_grant_a, ped_grant_b, ped_done_a, ped_done_b;
    wire ns_green_start_a, ns_green_start_b;
    wire wave_waiting_b, wave_permit_b, wave_timer_done;
    wire [3:0] state_a, state_b;
    wire [7:0] adaptive_green_time_a, adaptive_green_time_b;
    wire [2:0] sampled_density_a, sampled_density_b;

    integer errors = 0;
    integer cycle_count = 0;
    integer service_count_a = 0;
    integer service_count_b = 0;
    integer wave_pairs = 0;
    integer emergency_checks = 0;
    integer density_pairs = 0;
    integer random_cycles_done = 0;
    integer batch_active = 0;
    integer batch_seen = 0;
    integer batch_first = -1;
    integer batch_second = -1;
    integer batch_expected_first = -1;
    integer fairness_batches_passed = 0;
    reg reference_priority_a = 1'b1;
    reg reference_grant_a_previous = 1'b0;
    reg reference_grant_b_previous = 1'b0;
    reg expected_grant_a_at_edge;
    reg expected_grant_b_at_edge;
    reg verification_passed = 1'b0;
    integer seed = 32'h51A7C0DE;
    integer i;
    integer guard_count;
    integer saved_a;
    integer saved_b;
    integer cycle_a;
    integer cycle_b;
    integer exp_a;
    integer exp_b;
    integer random_value;

    localparam [3:0] ST_ALL_RED_TO_NS = 4'd0;
    localparam [3:0] ST_NS_GREEN      = 4'd1;
    localparam [3:0] ST_NS_YELLOW     = 4'd2;
    localparam [3:0] ST_ALL_RED_TO_EW = 4'd3;
    localparam [3:0] ST_EW_GREEN      = 4'd4;
    localparam [3:0] ST_EW_YELLOW     = 4'd5;
    localparam [3:0] ST_PED_SERVICE   = 4'd6;
    localparam [3:0] ST_EMERGENCY_RED = 4'd7;

    amtgc_top #(
        .COUNTER_WIDTH(8),
        .A_GREEN_TIME(10),
        .B_GREEN_TIME(8),
        .YELLOW_TIME(2),
        .RED_TIME(2),
        .PED_TIME(3),
        .MIN_GREEN_TIME(5),
        .MAX_GREEN_TIME(20),
        .WAVE_DELAY(4)
    ) dut (
        .clk(clk),
        .rst(rst),
        .emergency_override(emergency_override),
        .ped_button_a(ped_button_a),
        .ped_button_b(ped_button_b),
        .traffic_density_a(traffic_density_a),
        .traffic_density_b(traffic_density_b),
        .ns_g_a(ns_g_a), .ns_y_a(ns_y_a), .ns_r_a(ns_r_a),
        .ew_g_a(ew_g_a), .ew_y_a(ew_y_a), .ew_r_a(ew_r_a),
        .ns_g_b(ns_g_b), .ns_y_b(ns_y_b), .ns_r_b(ns_r_b),
        .ew_g_b(ew_g_b), .ew_y_b(ew_y_b), .ew_r_b(ew_r_b),
        .ped_walk_a(ped_walk_a),
        .ped_walk_b(ped_walk_b),
        .ped_req_a(ped_req_a),
        .ped_req_b(ped_req_b),
        .ped_grant_a(ped_grant_a),
        .ped_grant_b(ped_grant_b),
        .ped_done_a(ped_done_a),
        .ped_done_b(ped_done_b),
        .ns_green_start_a(ns_green_start_a),
        .ns_green_start_b(ns_green_start_b),
        .wave_waiting_b(wave_waiting_b),
        .wave_permit_b(wave_permit_b),
        .wave_timer_done(wave_timer_done),
        .state_a(state_a),
        .state_b(state_b),
        .adaptive_green_time_a(adaptive_green_time_a),
        .adaptive_green_time_b(adaptive_green_time_b),
        .sampled_density_a(sampled_density_a),
        .sampled_density_b(sampled_density_b)
    );

    // Continuous safety scoreboard and event counters.
    always @(posedge clk) begin
        cycle_count = cycle_count + 1;
        #1;
        if (!rst) begin
            if (ns_g_a && ew_g_a) begin
                $display("FAIL cycle %0d: Junction A conflicting greens.", cycle_count);
                errors = errors + 1;
            end
            if (ns_g_b && ew_g_b) begin
                $display("FAIL cycle %0d: Junction B conflicting greens.", cycle_count);
                errors = errors + 1;
            end
            if (ped_walk_a && (!ns_r_a || !ew_r_a)) begin
                $display("FAIL cycle %0d: A pedestrian walk without both-red.", cycle_count);
                errors = errors + 1;
            end
            if (ped_walk_b && (!ns_r_b || !ew_r_b)) begin
                $display("FAIL cycle %0d: B pedestrian walk without both-red.", cycle_count);
                errors = errors + 1;
            end
            if (ped_grant_a && ped_grant_b) begin
                $display("FAIL cycle %0d: arbiter granted both junctions.", cycle_count);
                errors = errors + 1;
            end
            if ((adaptive_green_time_a < 5) || (adaptive_green_time_a > 20)) begin
                $display("FAIL cycle %0d: A adaptive time outside 5..20.", cycle_count);
                errors = errors + 1;
            end
            if ((adaptive_green_time_b < 5) || (adaptive_green_time_b > 20)) begin
                $display("FAIL cycle %0d: B adaptive time outside 5..20.", cycle_count);
                errors = errors + 1;
            end
        end
    end

    // Scoreboard models completion-based round robin independently of the DUT.
    // A fully drained two-service batch can restore its starting priority.
    always @(posedge clk) begin
        if (rst) begin
            reference_priority_a = 1'b1;
            reference_grant_a_previous = 1'b0;
            reference_grant_b_previous = 1'b0;
        end else begin
            expected_grant_a_at_edge = ped_req_a && (!ped_req_b || reference_priority_a);
            expected_grant_b_at_edge = ped_req_b && (!ped_req_a || !reference_priority_a);
            if (reference_grant_a_previous && !ped_req_a)
                reference_priority_a = 1'b0;
            else if (reference_grant_b_previous && !ped_req_b)
                reference_priority_a = 1'b1;
            reference_grant_a_previous = expected_grant_a_at_edge;
            reference_grant_b_previous = expected_grant_b_at_edge;
        end
        #2;
        if (!rst && ((ped_grant_a !== (ped_req_a &&
                (!ped_req_b || reference_priority_a))) ||
            (ped_grant_b !== (ped_req_b &&
                (!ped_req_a || !reference_priority_a))))) begin
            $display("FAIL: pedestrian grants disagree with round-robin reference.");
            errors = errors + 1;
        end
    end

    // Count stable, clock-sampled walk transitions. The combinational
    // Moore decoder may toggle transiently within a simulation time step;
    // raw posedge ped_walk monitors can double-count a single service.
    reg walk_a_previous = 1'b0;
    reg walk_b_previous = 1'b0;
    always @(posedge clk) begin
        #2;
        if (rst) begin
            walk_a_previous = 1'b0;
            walk_b_previous = 1'b0;
        end else begin
            if (ped_walk_a && !walk_a_previous) begin
                service_count_a = service_count_a + 1;
                if (batch_active) begin
                    if (batch_seen == 0) batch_first = 0;
                    else if (batch_seen == 1) batch_second = 0;
                    batch_seen = batch_seen + 1;
                end
            end
            if (ped_walk_b && !walk_b_previous) begin
                service_count_b = service_count_b + 1;
                if (batch_active) begin
                    if (batch_seen == 0) batch_first = 1;
                    else if (batch_seen == 1) batch_second = 1;
                    batch_seen = batch_seen + 1;
                end
            end
            walk_a_previous = ped_walk_a;
            walk_b_previous = ped_walk_b;
        end
    end

    // Record and check each measured green-wave pair.
    integer last_a_start_cycle = -1;
    always @(posedge clk) begin
        #1;
        if (ns_green_start_a)
            last_a_start_cycle = cycle_count;
        if (ns_green_start_b && (last_a_start_cycle >= 0)) begin
            if ((cycle_count - last_a_start_cycle) == 4) begin
                wave_pairs = wave_pairs + 1;
            end
            else begin
                $display("FAIL: green-wave offset %0d cycles, expected 4.",
                         cycle_count - last_a_start_cycle);
                errors = errors + 1;
            end
        end
    end

    function integer expected_green;
        input [2:0] density;
        input integer base_time;
        integer value;
        begin
            if (density <= 2)
                value = 5 + ((density * (base_time - 5)) / 2);
            else
                value = base_time + (((density - 2) * (20 - base_time)) / 5);
            if (value < 5) value = 5;
            if (value > 20) value = 20;
            expected_green = value;
        end
    endfunction

    task wait_for_state_a;
        input [3:0] wanted_state;
        input integer max_cycles;
        integer n;
        begin
            n = 0;
            while ((state_a !== wanted_state) && (n < max_cycles)) begin
                @(posedge clk); #1;
                n = n + 1;
            end
            if (state_a !== wanted_state) begin
                $display("FAIL: timed out waiting for Junction A state %0d.", wanted_state);
                errors = errors + 1;
            end
        end
    endtask

    task wait_for_both_services;
        input integer target_a;
        input integer target_b;
        integer n;
        begin
            n = 0;
            while (((service_count_a < target_a) ||
                    (service_count_b < target_b)) && (n < 3000)) begin
                @(posedge clk); #1;
                n = n + 1;
            end
            if ((service_count_a < target_a) ||
                (service_count_b < target_b)) begin
                $display("FAIL: pedestrian service timeout. A=%0d B=%0d",
                         service_count_a, service_count_b);
                errors = errors + 1;
            end
        end
    endtask

    task pulse_both_ped_buttons;
        begin
            @(negedge clk);
            ped_button_a = 1'b1;
            ped_button_b = 1'b1;
            @(negedge clk);
            ped_button_a = 1'b0;
            ped_button_b = 1'b0;
        end
    endtask

    task check_emergency_in_phase;
        input [3:0] phase_state;
        begin
            wait_for_state_a(phase_state, 3000);
            if (state_a === phase_state) begin
                @(negedge clk);
                emergency_override = 1'b1;
                @(posedge clk); #1;
                if ((state_a !== ST_EMERGENCY_RED) ||
                    (state_b !== ST_EMERGENCY_RED) ||
                    !(ns_r_a && ew_r_a && ns_r_b && ew_r_b) ||
                    ns_g_a || ns_y_a || ew_g_a || ew_y_a ||
                    ns_g_b || ns_y_b || ew_g_b || ew_y_b) begin
                    $display("FAIL: emergency all-red check failed from phase %0d.", phase_state);
                    errors = errors + 1;
                end
                else begin
                    emergency_checks = emergency_checks + 1;
                    $display("PASS: emergency override from Junction A state %0d.", phase_state);
                end
                repeat (2) @(negedge clk);
                emergency_override = 1'b0;
                wait_for_state_a(ST_ALL_RED_TO_NS, 20);
            end
        end
    endtask

    task check_density_pair;
        input [2:0] density_a;
        input [2:0] density_b;
        integer a_cycle;
        integer b_cycle;
        integer exp_time_a;
        integer exp_time_b;
        begin
            @(negedge clk);
            traffic_density_a = density_a;
            traffic_density_b = density_b;

            @(posedge ns_green_start_a); #1;
            a_cycle = cycle_count;
            exp_time_a = expected_green(density_a, 10);
            if ((sampled_density_a !== density_a) ||
                (adaptive_green_time_a !== exp_time_a)) begin
                $display("FAIL: A density input=%0d sampled=%0d target=%0d expected=%0d.",
                         density_a, sampled_density_a, adaptive_green_time_a, exp_time_a);
                errors = errors + 1;
            end

            @(posedge ns_green_start_b); #1;
            b_cycle = cycle_count;
            exp_time_b = expected_green(density_b, 8);
            if ((sampled_density_b !== density_b) ||
                (adaptive_green_time_b !== exp_time_b)) begin
                $display("FAIL: B density input=%0d sampled=%0d target=%0d expected=%0d.",
                         density_b, sampled_density_b, adaptive_green_time_b, exp_time_b);
                errors = errors + 1;
            end

            if ((b_cycle - a_cycle) == 4) begin
                density_pairs = density_pairs + 1;
                $display("PASS: density pair A=%0d B=%0d, wave offset=4 cycles.",
                         density_a, density_b);
            end
            else begin
                $display("FAIL: density pair A=%0d B=%0d, offset=%0d.",
                         density_a, density_b, b_cycle-a_cycle);
                errors = errors + 1;
            end
        end
    endtask

    integer batch;
    integer random_seed;
    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("waveforms/amtgc.vcd");
            $dumpvars(0, amtgc_tb);
        end
        $display("============================================");
        $display("AMTGC FULL SYSTEM SELF-CHECKING VERIFICATION");
        $display("============================================");

        // Initial reset.
        repeat (3) @(negedge clk);
        rst = 1'b0;
        repeat (2) @(posedge clk);

        // Directed density and green-wave tests: at least five combinations.
        check_density_pair(3'd0, 3'd0);
        check_density_pair(3'd2, 3'd2);
        check_density_pair(3'd7, 3'd7);
        check_density_pair(3'd0, 3'd7);
        check_density_pair(3'd6, 3'd1);
        check_density_pair(3'd3, 3'd5);
        $display("Density/green-wave combinations completed: %0d.", density_pairs);

        // Emergency override during every vehicle/pedestrian traffic phase.
        check_emergency_in_phase(ST_ALL_RED_TO_NS);
        check_emergency_in_phase(ST_NS_GREEN);
        check_emergency_in_phase(ST_NS_YELLOW);
        check_emergency_in_phase(ST_ALL_RED_TO_EW);
        check_emergency_in_phase(ST_EW_GREEN);
        check_emergency_in_phase(ST_EW_YELLOW);

        // Create a pedestrian request and test emergency during pedestrian walk.
        pulse_both_ped_buttons();
        wait_for_state_a(ST_PED_SERVICE, 3000);
        check_emergency_in_phase(ST_PED_SERVICE);

        // Reset during active operation, not only at time zero.
        wait_for_state_a(ST_NS_GREEN, 3000);
        @(negedge clk);
        rst = 1'b1;
        repeat (2) @(posedge clk);
        #1;
        if ((state_a !== ST_ALL_RED_TO_NS) ||
            (state_b !== ST_ALL_RED_TO_NS) ||
            !(ns_r_a && ew_r_a && ns_r_b && ew_r_b)) begin
            $display("FAIL: active reset did not return both junctions to all-red reset state.");
            errors = errors + 1;
        end
        else
            $display("PASS: reset asserted during active traffic operation.");
        @(negedge clk);
        rst = 1'b0;

        // Back-to-back emergency assertion/deassertion with no idle cycle.
        for (i = 0; i < 10; i = i + 1) begin
            @(negedge clk);
            emergency_override = 1'b1;
            @(posedge clk); #1;
            if (!(ns_r_a && ew_r_a && ns_r_b && ew_r_b)) begin
                $display("FAIL: rapid emergency assertion %0d did not force all-red.", i);
                errors = errors + 1;
            end
            emergency_checks = emergency_checks + 1;
            @(negedge clk);
            emergency_override = 1'b0;
        end
        repeat (5) @(posedge clk);

        // More than 100 simultaneous pedestrian request pairs.
        // Each pair must result in exactly one A service and one B service.
        for (batch = 0; batch < 101; batch = batch + 1) begin
            guard_count = 0;
            while ((ped_req_a || ped_req_b || ped_walk_a || ped_walk_b) &&
                   (guard_count < 3000)) begin
                @(posedge clk); #1;
                guard_count = guard_count + 1;
            end
            if (guard_count >= 3000) begin
                $display("FAIL: previous pedestrian transaction did not clear.");
                errors = errors + 1;
            end

            // Let the last completion update the reference priority.
            @(negedge clk);
            @(posedge clk); #3;
            batch_expected_first = reference_priority_a ? 0 : 1;
            saved_a = service_count_a;
            saved_b = service_count_b;
            batch_seen = 0;
            batch_first = -1;
            batch_second = -1;
            batch_active = 1;
            pulse_both_ped_buttons();
            wait_for_both_services(saved_a + 1, saved_b + 1);
            guard_count = 0;
            while ((ped_req_a || ped_req_b || ped_walk_a || ped_walk_b) &&
                   (guard_count < 3000)) begin
                @(posedge clk); #3;
                guard_count = guard_count + 1;
            end
            batch_active = 0;
            if ((guard_count >= 3000) ||
                (batch_seen != 2) ||
                (batch_first != batch_expected_first) ||
                (batch_second != (1 - batch_expected_first)) ||
                (service_count_a != saved_a + 1) ||
                (service_count_b != saved_b + 1)) begin
                $display("FAIL: fairness batch %0d expected first=%0d; seen=%0d first=%0d second=%0d",
                         batch, batch_expected_first, batch_seen, batch_first, batch_second);
                errors = errors + 1;
            end else begin
                fairness_batches_passed = fairness_batches_passed + 1;
                $display("PASS: fairness batch %0d first=%0d second=%0d", batch, batch_first, batch_second);
            end
        end
        $display("Pedestrian fairness batches passed: %0d / 101.", fairness_batches_passed);

        // Randomized traffic-density and pedestrian-input activity.
        // 500 cycles provides repeatable, bounded stimulus for dynamic checks.
        for (i = 0; i < 500; i = i + 1) begin
            @(negedge clk);
            random_value = $random(seed);
            traffic_density_a = random_value[2:0];
            traffic_density_b = random_value[5:3];
            ped_button_a = (random_value[8:5] == 4'h3);
            ped_button_b = (random_value[12:9] == 4'h5);
            @(negedge clk);
            ped_button_a = 1'b0;
            ped_button_b = 1'b0;
            random_cycles_done = random_cycles_done + 1;
        end

        // Final directed maximum-density check.
        @(negedge clk);
        traffic_density_a = 3'd7;
        traffic_density_b = 3'd7;
        @(posedge ns_green_start_a); #1;
        exp_a = adaptive_green_time_a;
        if (sampled_density_a != 3'd7) exp_a = -1;
        @(posedge ns_green_start_b); #3;
        if ((exp_a != 20) || (sampled_density_b != 3'd7) ||
            (adaptive_green_time_b != 20)) begin
            $display("FAIL: maximum-density green target was not 20 cycles for both junctions.");
            errors = errors + 1;
        end
        else
            $display("PASS: maximum density applies the 20-cycle green limit.");

        $display("--------------------------------------------------");
        $display("SUMMARY: wave pairs=%0d, density pairs=%0d", wave_pairs, density_pairs);
        $display("SUMMARY: emergency checks=%0d, pedestrian services A=%0d B=%0d",
                 emergency_checks, service_count_a, service_count_b);
        $display("SUMMARY: randomized cycles=%0d", random_cycles_done);

        if ((density_pairs == 6) &&
            (emergency_checks == 17) &&
            (fairness_batches_passed == 101) &&
            (service_count_a >= 101) &&
            (service_count_b >= 101) &&
            (random_cycles_done == 500) &&
            (errors == 0)) begin
            verification_passed = 1'b1;
            $display("ALL SELF-CHECKING TESTS PASSED.");
        end
        else begin
            $fatal(1, "VERIFICATION FAILED: errors=%0d.", errors);
        end
        $finish;
    end

    initial begin
        #5000000;
        $fatal(1, "FAIL: global timeout. state_a=%0d state_b=%0d req_a=%b req_b=%b",
                 state_a, state_b, ped_req_a, ped_req_b);
        $finish;
    end

endmodule

