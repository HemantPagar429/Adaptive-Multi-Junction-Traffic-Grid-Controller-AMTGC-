# Task 6: Technical Report

## Adaptive Multi-Junction Traffic Grid Controller (AMTGC)

## Abstract

The Adaptive Multi-Junction Traffic Grid Controller (AMTGC) is a Verilog HDL design for coordinating two adjacent traffic junctions. Each junction controls north-south and east-west vehicle phases. The design includes traffic-density-based green-time adjustment, green-wave coordination between the junctions, shared round-robin pedestrian arbitration, and emergency all-red control. A unified self-checking testbench is provided for the integrated design. A dedicated arbitration test has been added; fresh ModelSim verification is pending.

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

## 7. Verification status and fairness correction

The original evaluation identified a fixed A-first integration assertion and
missing evidence. The arbiter updates priority after each granted request is
withdrawn. In a fully drained pair, two completions may restore the starting
priority; requiring alternate first winners in consecutive fully drained pairs
would be incorrect. The revised integration scoreboard tracks the completion
policy and checks one service per junction in all 101 batches. The new isolated
arbiter test explicitly exercises 101 alternating contention decisions.

Fresh ModelSim transcript and waveform captures are pending. No PASS statistics
from a previous run are represented as results for the revised source.
See `verification_coverage.md`, `bug_log.md`, and `assumptions.md`.

## 8. Simulation procedure

From the repository root in ModelSim, run:

```tcl
do sim/run_sim.do
```

The script compiles the RTL and both testbenches, executes the unit test and integrated test, saves a transcript and WLF, and loads key wave signals in GUI mode. Icarus simulation is available separately using `bash sim/run_iverilog.sh`.

## 9. Challenges and design considerations

- Coordinating two independent junction FSMs requires a defined start event, timer, and permit handshake.
- A one-cycle timer-done pulse could be missed if the receiving controller is not ready. The top-level pending-permit register holds the permit until Junction B consumes it.
- Simultaneous pedestrian requests require arbitration and priority rotation to avoid persistent preference for one junction.
- Emergency activation must override normal phase progression and clear green-wave coordination state.
- Adaptive green time must remain within the configured minimum and maximum values.

## 10. Limitations and future improvements

- The current design accepts traffic density as a 3-bit input. Sensor interfaces and density-estimation logic are not part of this RTL package.
- The current evidence is simulation-based. FPGA implementation, timing closure, hardware-in-the-loop testing, and field validation are not included in the supplied project archive.
- An arbiter unit test is included. Additional unit-level timer and junction-controller tests could be added.
- Further work could include configurable phase plans, additional junctions, vehicle/pedestrian priority policies, and FPGA resource/timing analysis.

## 11. Conclusion

The unchanged AMTGC RTL integrates adaptive traffic phases, shared pedestrian
arbitration, green-wave timing and emergency override. The revised testbench and
scripts address the evaluation findings at source level; final acceptance is
conditional on fresh successful simulation, waveforms and personal deliverables.

## 12. Evidence and repository

Repository: https://github.com/HemantPagar429/Adaptive-Multi-Junction-Traffic-Grid-Controller-AMTGC-

The architecture document is explicitly an as-built reconstruction.
Fresh ModelSim evidence, original planning provenance, signed attestation and
6-10 minute student demo must be supplied before resubmission.
