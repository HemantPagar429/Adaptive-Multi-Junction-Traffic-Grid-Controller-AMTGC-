# Task 6: Technical Report

## Adaptive Multi-Junction Traffic Grid Controller (AMTGC)

## Abstract

The Adaptive Multi-Junction Traffic Grid Controller (AMTGC) is a Verilog HDL design for coordinating two adjacent traffic junctions. Each junction controls north-south and east-west vehicle phases. The design includes traffic-density-based green-time adjustment, green-wave coordination between the junctions, shared round-robin pedestrian arbitration, and emergency all-red control. A unified self-checking testbench verifies the integrated design in ModelSim. The supplied transcript records successful completion of the self-checking tests.

## 1. Introduction

Conventional fixed-time traffic signals use predetermined phase durations. Such timing may not reflect changing traffic demand. Coordination between nearby junctions can also be difficult when each controller operates independently. Pedestrian requests and emergency conditions introduce additional requirements.

AMTGC addresses these control challenges at RTL level by combining two junction controllers with shared pedestrian arbitration and a green-wave timing mechanism. The project is a simulation-based digital design and does not claim physical road deployment.

## 2. Objectives

- Implement two coordinated traffic junctions in Verilog HDL.
- Provide separate NS and EW vehicle signal control at each junction.
- Calculate green intervals from 3-bit traffic-density inputs, within configured bounds.
- Coordinate the NS green-start events of the two junctions.
- Serve pedestrian requests using a shared round-robin arbiter.
- Force emergency red behavior when the emergency override is asserted.
- Verify the integrated design using self-checking simulation.

## 3. System architecture

The top-level module `amtgc_top` instantiates two copies of `junction_controller`, one `ped_arbiter`, and one `generic_timer` for green-wave timing. Junction A's NS green-start event starts the timer. The timer completion produces a permit for Junction B. A pending-permit register holds the permit until Junction B consumes it. Emergency override clears the timer and the pending coordination state.

The pedestrian arbiter receives requests from both junction controllers and grants one request at a time. Its priority rotates after the currently granted request is withdrawn.

## 4. RTL implementation

### 4.1 `generic_timer.v`

This reusable timer has synchronous active-high reset, clear, start, programmable count target, busy status, count output, and a one-clock-cycle done pulse. The source treats a zero count target as a one-cycle interval.

### 4.2 `ped_arbiter.v`

The arbiter supports requests from Junction A and Junction B. If only one request is active, it grants that request. If both are active, it grants according to the stored next-priority bit. The priority rotates when the previously granted request deasserts.

### 4.3 `junction_controller.v`

Each instance controls one junction. The controller includes traffic-phase sequencing, pedestrian service, emergency handling, and adaptive green-time calculation. The integration testbench identifies the following state codes: 0 all-red before NS, 1 NS green, 2 NS yellow, 3 all-red before EW, 4 EW green, 5 EW yellow, 6 pedestrian service, and 7 emergency red.

### 4.4 `amtgc_top.v`

The top-level module connects both junction controllers to the shared arbiter and green-wave timer. The source defines `WAVE_TIMER_TARGET` as `WAVE_DELAY - 2` and comments that `WAVE_DELAY` must be at least 3. The supplied integration testbench uses `WAVE_DELAY=4` and checks an observed four-cycle start offset.

## 5. Adaptive green-time method

The testbench's expected-value function and the controller's design use a piecewise mapping based on the 3-bit density value. For the supplied test configuration, the base green times are 10 cycles for Junction A and 8 cycles for Junction B, with a minimum of 5 and maximum of 20 cycles. Density is sampled for the green phase. The testbench checks six density pairs and separately checks the maximum-density upper limit.

## 6. Verification methodology

The supplied file `tb/amtgc_tb.v` is a unified self-checking integration testbench. It generates a 10 ns clock period and instantiates the complete top-level design with these values:

| Parameter | Testbench value |
|---|---:|
| `COUNTER_WIDTH` | 8 |
| `A_GREEN_TIME` | 10 |
| `B_GREEN_TIME` | 8 |
| `YELLOW_TIME` | 2 |
| `RED_TIME` | 2 |
| `PED_TIME` | 3 |
| `MIN_GREEN_TIME` | 5 |
| `MAX_GREEN_TIME` | 20 |
| `WAVE_DELAY` | 4 |

The testbench checks traffic-light mutual exclusion, pedestrian safety conditions, green-wave offset, density-dependent timing, pedestrian request fairness, emergency behavior, reset during operation, and randomized traffic/request stimulus.

## 7. Simulation results recorded in the supplied transcript

The existing ModelSim transcript in the project archive reports:

| Verification item | Recorded result |
|---|---:|
| Density/green-wave combinations | 6 completed |
| Measured green-wave pairs | 79 |
| Emergency checks | 17 |
| Pedestrian fairness batches | 101 |
| Expected services represented by fairness batches | 202 |
| Total pedestrian services reported | Junction A: 121; Junction B: 125 |
| Randomized cycles | 500 |
| Final self-checking result | `ALL SELF-CHECKING TESTS PASSED.` |
| Simulation finish time | 48286 ns |

The transcript includes PASS messages for density pairs `(0,0)`, `(2,2)`, `(7,7)`, `(0,7)`, `(6,1)`, and `(3,5)`, each reporting a four-cycle wave offset. It also reports emergency checks from Junction A states 0 through 6, reset during active traffic operation, and the maximum-density 20-cycle green limit.

These values are transcribed from the supplied ModelSim transcript. The project packaging process did not rerun ModelSim, so this report does not claim a new simulation run.

## 8. Simulation procedure

From the repository root in ModelSim, run:

```tcl
do sim/run_sim.do
```

The script creates the `work` library, compiles the four RTL modules and the integration testbench, launches `work.amtgc_tb`, adds key signals to the Wave window, and runs the simulation to completion.

## 9. Challenges and design considerations

- Coordinating two independent junction FSMs requires a defined start event, timer, and permit handshake.
- A one-cycle timer-done pulse could be missed if the receiving controller is not ready. The top-level pending-permit register holds the permit until Junction B consumes it.
- Simultaneous pedestrian requests require arbitration and priority rotation to avoid persistent preference for one junction.
- Emergency activation must override normal phase progression and clear green-wave coordination state.
- Adaptive green time must remain within the configured minimum and maximum values.

## 10. Limitations and future improvements

- The current design accepts traffic density as a 3-bit input. Sensor interfaces and density-estimation logic are not part of this RTL package.
- The current evidence is simulation-based. FPGA implementation, timing closure, hardware-in-the-loop testing, and field validation are not included in the supplied project archive.
- Additional unit-level testbenches could be added for the timer, arbiter, and individual junction controller. The supplied project contains one unified integration testbench.
- Further work could include configurable phase plans, additional junctions, vehicle/pedestrian priority policies, and FPGA resource/timing analysis.

## 11. Conclusion

The supplied AMTGC RTL integrates two traffic junction controllers with adaptive green timing, green-wave coordination, pedestrian round-robin arbitration, and emergency override. The provided self-checking integration testbench and ModelSim transcript record successful completion of the tested scenarios, including six density pairs, pedestrian fairness batches, emergency checks, and 500 randomized cycles. The result is a documented RTL simulation project suitable for repository-based review, subject to the stated simulation-only scope and limitations.

## 12. Evidence source note

This report is based on the supplied Verilog RTL, integration testbench, waveform command file, and ModelSim transcript. No separate original Task 6 report or assignment rubric was included in the inspected project archive.
