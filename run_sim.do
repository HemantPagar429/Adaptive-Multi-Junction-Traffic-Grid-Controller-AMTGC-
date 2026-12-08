# AMTGC ModelSim compile, simulate, and waveform setup script.
# Run this script from the AMTGC-Verilog-Project root directory:
#   do sim/run_sim.do

transcript on
if {[file exists work]} {
    vdel -lib work -all
}
vlib work
vmap work work

vlog -work work rtl/generic_timer.v
vlog -work work rtl/ped_arbiter.v
vlog -work work rtl/junction_controller.v
vlog -work work rtl/amtgc_top.v
vlog -work work tb/amtgc_tb.v

vsim -voptargs=+acc work.amtgc_tb

add wave -divider "CLOCK AND RESET"
add wave sim:/amtgc_tb/clk
add wave sim:/amtgc_tb/rst
add wave -divider "EMERGENCY OVERRIDE"
add wave sim:/amtgc_tb/emergency_override
add wave -divider "JUNCTION A LIGHTS"
add wave sim:/amtgc_tb/ns_g_a
add wave sim:/amtgc_tb/ns_y_a
add wave sim:/amtgc_tb/ns_r_a
add wave sim:/amtgc_tb/ew_g_a
add wave sim:/amtgc_tb/ew_y_a
add wave sim:/amtgc_tb/ew_r_a
add wave -divider "JUNCTION B LIGHTS"
add wave sim:/amtgc_tb/ns_g_b
add wave sim:/amtgc_tb/ns_y_b
add wave sim:/amtgc_tb/ns_r_b
add wave sim:/amtgc_tb/ew_g_b
add wave sim:/amtgc_tb/ew_y_b
add wave sim:/amtgc_tb/ew_r_b
add wave -divider "PEDESTRIAN CONTROL"
add wave sim:/amtgc_tb/ped_button_a
add wave sim:/amtgc_tb/ped_button_b
add wave sim:/amtgc_tb/ped_req_a
add wave sim:/amtgc_tb/ped_req_b
add wave sim:/amtgc_tb/ped_grant_a
add wave sim:/amtgc_tb/ped_grant_b
add wave sim:/amtgc_tb/ped_walk_a
add wave sim:/amtgc_tb/ped_walk_b
add wave sim:/amtgc_tb/ped_done_a
add wave sim:/amtgc_tb/ped_done_b
add wave -divider "ADAPTIVE TRAFFIC CONTROL"
add wave -radix unsigned sim:/amtgc_tb/traffic_density_a
add wave -radix unsigned sim:/amtgc_tb/traffic_density_b
add wave -radix unsigned sim:/amtgc_tb/sampled_density_a
add wave -radix unsigned sim:/amtgc_tb/sampled_density_b
add wave -radix unsigned sim:/amtgc_tb/adaptive_green_time_a
add wave -radix unsigned sim:/amtgc_tb/adaptive_green_time_b
add wave -divider "GREEN WAVE COORDINATION"
add wave sim:/amtgc_tb/ns_green_start_a
add wave sim:/amtgc_tb/ns_green_start_b
add wave sim:/amtgc_tb/wave_waiting_b
add wave sim:/amtgc_tb/wave_permit_b
add wave sim:/amtgc_tb/wave_timer_done
add wave -divider "FSM STATES AND TEST COUNTERS"
add wave -radix unsigned sim:/amtgc_tb/state_a
add wave -radix unsigned sim:/amtgc_tb/state_b
add wave -radix unsigned sim:/amtgc_tb/errors
add wave -radix unsigned sim:/amtgc_tb/service_count_a
add wave -radix unsigned sim:/amtgc_tb/service_count_b
add wave -radix unsigned sim:/amtgc_tb/wave_pairs
add wave -radix unsigned sim:/amtgc_tb/emergency_checks
add wave -radix unsigned sim:/amtgc_tb/density_pairs
add wave -radix unsigned sim:/amtgc_tb/random_cycles_done

configure wave -namecolwidth 250
configure wave -valuecolwidth 100
configure wave -timelineunits ns
run -all
