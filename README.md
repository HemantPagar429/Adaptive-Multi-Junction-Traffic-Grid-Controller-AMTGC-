# Adaptive Multi-Junction Traffic Grid Controller (AMTGC)

A Verilog HDL project that models two coordinated four-way traffic junctions. The design combines adaptive green-time control, green-wave coordination, pedestrian request arbitration, and emergency override. The RTL includes a self-checking integration testbench for ModelSim; verification of this revision is pending fresh evidence.

**Repository:** https://github.com/HemantPagar429/Adaptive-Multi-Junction-Traffic-Grid-Controller-AMTGC-

## Repository structure

- `rtl/` - four original RTL modules
- `tb/` - integrated scoreboard and dedicated round-robin test
- `sim/` - ModelSim and Icarus Verilog run scripts
- `docs/` - architecture, technical report, bug log, assumptions and checklist
- `logs/` and `waveforms/` - fresh simulation evidence output locations
- `video/` - demonstration guide and link status
- `report.pdf` - revised technical report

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

## Run in ModelSim / Questa

From the repository root, in the ModelSim Transcript console:

```tcl
do sim/run_sim.do
```

For batch execution from a system shell: `vsim -c -do sim/run_sim.do`.
The script compiles both testbenches, runs the arbiter unit test and the integrated
system test, writes `logs/modelsim_transcript.txt` and records `waveforms/amtgc.wlf`.
In GUI mode, the Wave window remains open for screenshot capture.

## Alternative reproducible simulation

With Icarus Verilog installed, run `bash sim/run_iverilog.sh` from the root.
The script writes a transcript and VCD. The GitHub Actions workflow attempts this
same run and uploads its outputs as artifacts. This is not a ModelSim transcript.

## Fairness correction

The arbiter rotates priority after a granted request is withdrawn. After **both**
requests in a batch complete, priority can return to the original winner. An
alternating batch index is therefore not a correct oracle. The integration test
uses an independent completion-based priority scoreboard and checks exactly one
service per junction, in the expected order, for each of 101 drained batches.
The dedicated arbiter test checks 101 alternating contention decisions by
withdrawing and reasserting only the winner while the other request stays active.

## Verification evidence

The revised tests are not yet certified by a fresh ModelSim transcript or
screenshots. Prior reported counts are historical, not proof of this revision.
See [verification coverage](docs/verification_coverage.md), [logs](logs/README.md)
and [waveform instructions](waveforms/README.md). The test must report both the arbiter
PASS and integration PASS with no failures. The original dated planning artifact,
personal attestation and student demo link must be supplied by the student.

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
| 8 | Wait for green-wave permit |

The state encoding above is taken from the supplied integration testbench constants.

## Scope and limitations

- This repository contains a digital RTL simulation project. It does not by itself demonstrate deployment on a physical FPGA, traffic-light hardware, or a live road network.
- Traffic density is supplied as a 3-bit digital input. A real deployment would need a sensor/interface subsystem to generate and validate this input.
- Timing values are simulation parameters and would require engineering validation for a real traffic installation.
- The repository includes an integrated testbench and an arbiter unit test; the timer and controller do not yet have separate unit tests.

## Tools

- Verilog HDL
- ModelSim / Questa-compatible simulation commands

## Drive Link of Project Files

- [https://drive.google.com/drive/folders/1xl6DS36wnpYtn1b6JK85MZnPnLvb7s5y?usp=sharing](https://drive.google.com/drive/folders/1xl6DS36wnpYtn1b6JK85MZnPnLvb7s5y?usp=sharing)

## License

No license is included. Add a license only if you have permission to publish the project under its terms.
