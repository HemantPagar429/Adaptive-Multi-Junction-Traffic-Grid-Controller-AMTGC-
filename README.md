# Adaptive Multi-Junction Traffic Grid Controller (AMTGC)

A Verilog HDL project that models two coordinated four-way traffic junctions. The design combines adaptive green-time control, green-wave coordination, pedestrian request arbitration, and emergency override. The RTL is verified with a self-checking integration testbench in ModelSim.

## Repository structure

```text
AMTGC-Verilog-Project/
├── README.md
├── docs/
│   ├── Task1_System_Architecture_Plan.md
│   └── Task6_Technical_Report.md
├── rtl/
│   ├── generic_timer.v
│   ├── ped_arbiter.v
│   ├── junction_controller.v
│   └── amtgc_top.v
├── tb/
│   └── amtgc_tb.v
└── sim/
    └── run_sim.do
```

## Main features

1. **Two-junction operation:** Junction A and Junction B each control north-south (NS) and east-west (EW) traffic phases.
2. **Adaptive green time:** Each junction samples a 3-bit traffic-density input and calculates a green interval within the configured minimum and maximum limits.
3. **Green-wave coordination:** Junction B's NS green-start event is coordinated to follow Junction A's NS green-start event by the configured delay. The supplied verification configuration checks a four-clock-cycle offset.
4. **Pedestrian arbitration:** A shared round-robin arbiter selects between pending pedestrian requests from the two junctions.
5. **Emergency override:** Emergency input places the junction controllers into the emergency all-red state and clears the green-wave timing sequence.
6. **Reusable timer:** The generic timer provides a busy indication and a one-clock-cycle completion pulse.

## RTL module summary

| File | Responsibility |
|---|---|
| `rtl/generic_timer.v` | Parameterized synchronous timer with start, clear, busy, count, and done signals. A zero target is treated as a one-cycle interval. |
| `rtl/ped_arbiter.v` | Round-robin selection between Junction A and Junction B pedestrian requests. |
| `rtl/junction_controller.v` | Traffic-light FSM, pedestrian service, emergency handling, and adaptive green-time calculation for one junction. |
| `rtl/amtgc_top.v` | Integrates both junction controllers, pedestrian arbiter, and green-wave timer/permit logic. |

## Testbench

`tb/amtgc_tb.v` is the unified self-checking integration testbench. It instantiates the complete `amtgc_top` design and checks traffic-light safety, pedestrian behavior, green-wave timing, density-dependent green intervals, emergency behavior, reset behavior, and randomized operation.

The testbench configuration in the supplied source uses:

| Parameter | Value |
|---|---:|
| Clock period | 10 ns |
| Counter width | 8 bits |
| Junction A base green time | 10 cycles |
| Junction B base green time | 8 cycles |
| Yellow time | 2 cycles |
| All-red transition time | 2 cycles |
| Pedestrian service time | 3 cycles |
| Minimum green time | 5 cycles |
| Maximum green time | 20 cycles |
| Green-wave delay | 4 cycles |

These are testbench parameter values, not universal operating requirements. The top-level RTL has its own default parameter values, which can be overridden at instantiation.

## Run in ModelSim

1. Extract or clone this repository.
2. Open ModelSim.
3. Change the working directory to the repository root (`AMTGC-Verilog-Project`).
4. Run:

```tcl
do sim/run_sim.do
```

The script creates/maps the `work` library, compiles the RTL and testbench in dependency order, starts `amtgc_tb`, adds key signals to the Wave window, and runs the simulation to completion.

You can also run the steps manually:

```tcl
add wave -divider "CLOCK AND RESET"
add wave sim:/amtgc_tb/clk
add wave sim:/amtgc_tb/rst

add wave -divider "EMERGENCY OVERRIDE"
add wave sim:/amtgc_tb/emergency_override

add wave -divider "JUNCTION A FSM AND LIGHTS"
add wave -radix unsigned sim:/amtgc_tb/state_a
add wave sim:/amtgc_tb/ns_g_a
add wave sim:/amtgc_tb/ns_y_a
add wave sim:/amtgc_tb/ns_r_a
add wave sim:/amtgc_tb/ew_g_a
add wave sim:/amtgc_tb/ew_y_a
add wave sim:/amtgc_tb/ew_r_a

add wave -divider "JUNCTION B FSM AND LIGHTS"
add wave -radix unsigned sim:/amtgc_tb/state_b
add wave sim:/amtgc_tb/ns_g_b
add wave sim:/amtgc_tb/ns_y_b
add wave sim:/amtgc_tb/ns_r_b
add wave sim:/amtgc_tb/ew_g_b
add wave sim:/amtgc_tb/ew_y_b
add wave sim:/amtgc_tb/ew_r_b

add wave -divider "GREEN WAVE COORDINATION"
add wave sim:/amtgc_tb/ns_green_start_a
add wave sim:/amtgc_tb/ns_green_start_b
add wave sim:/amtgc_tb/wave_waiting_b
add wave sim:/amtgc_tb/wave_permit_b
add wave sim:/amtgc_tb/wave_timer_done

add wave -divider "PEDESTRIAN ARBITRATION"
add wave sim:/amtgc_tb/ped_button_a
add wave sim:/amtgc_tb/ped_button_b
add wave sim:/amtgc_tb/ped_req_a
add wave sim:/amtgc_tb/ped_req_b
add wave sim:/amtgc_tb/ped_grant_a
add wave sim:/amtgc_tb/ped_grant_b
add wave sim:/amtgc_tb/ped_walk_a
add wave sim:/amtgc_tb/ped_walk_b

add wave -divider "PEDESTRIAN COMPLETION"
add wave sim:/amtgc_tb/ped_done_a
add wave sim:/amtgc_tb/ped_done_b

add wave -divider "TRAFFIC DENSITY"
add wave -radix unsigned sim:/amtgc_tb/traffic_density_a
add wave -radix unsigned sim:/amtgc_tb/traffic_density_b
add wave -radix unsigned sim:/amtgc_tb/sampled_density_a
add wave -radix unsigned sim:/amtgc_tb/sampled_density_b

add wave -divider "ADAPTIVE GREEN TIME"
add wave -radix unsigned sim:/amtgc_tb/adaptive_green_time_a
add wave -radix unsigned sim:/amtgc_tb/adaptive_green_time_b

add wave -divider "VERIFICATION COUNTERS"
add wave -radix unsigned sim:/amtgc_tb/errors
add wave -radix unsigned sim:/amtgc_tb/service_count_a
add wave -radix unsigned sim:/amtgc_tb/service_count_b
add wave -radix unsigned sim:/amtgc_tb/wave_pairs
add wave -radix unsigned sim:/amtgc_tb/emergency_checks
add wave -radix unsigned sim:/amtgc_tb/density_pairs
add wave -radix unsigned sim:/amtgc_tb/random_cycles_done

configure wave -namecolwidth 220
configure wave -valuecolwidth 100
configure wave -timelineunits ns
```

## Verification evidence

The ModelSim transcript supplied with the project records the following results for the tested build:

- Six traffic-density pairs completed with the expected four-cycle green-wave offset.
- 79 measured green-wave pairs were reported in the summary.
- 17 emergency checks were reported.
- 101 simultaneous pedestrian-request fairness batches were completed, representing 202 expected junction services.
- The summary recorded 121 pedestrian services for Junction A and 125 for Junction B.
- 500 randomized cycles completed.
- The transcript ended with `ALL SELF-CHECKING TESTS PASSED.` and `$finish` at 48286 ns.

These are results recorded in the provided ModelSim transcript. They are not a claim that this repository was re-simulated during packaging. Refer to the original simulation transcript and waveform captures when submitting verification evidence.

## FSM state encoding used by the integration testbench

| State code | State name |
|---:|---|
| 0 | All red before NS phase |
| 1 | NS green |
| 2 | NS yellow |
| 3 | All red before EW phase |
| 4 | EW green |
| 5 | EW yellow |
| 6 | Pedestrian service |
| 7 | Emergency red |

The state encoding above is taken from the supplied integration testbench constants.

## Scope and limitations

- This repository contains a digital RTL simulation project. It does not by itself demonstrate deployment on a physical FPGA, traffic-light hardware, or a live road network.
- Traffic density is supplied as a 3-bit digital input. A real deployment would need a sensor/interface subsystem to generate and validate this input.
- Timing values are simulation parameters and would require engineering validation for a real traffic installation.
- The supplied project archive contains a unified integration testbench, not separate unit testbenches for every RTL module.

## Tools

- Verilog HDL
- ModelSim / Questa-compatible simulation commands

## Drive Link of Project Files

- [https://drive.google.com/drive/folders/1xl6DS36wnpYtn1b6JK85MZnPnLvb7s5y?usp=sharing](https://drive.google.com/drive/folders/1xl6DS36wnpYtn1b6JK85MZnPnLvb7s5y?usp=sharing)

## License

No license is included. Add a license only if you have permission to publish the project under its terms.
