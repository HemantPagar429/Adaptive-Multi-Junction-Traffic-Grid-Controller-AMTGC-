# Task 1: System Architecture Plan (as-built reconstruction)

**Provenance:** Reconstructed from implemented RTL, not an original dated pre-RTL submission. Add the original dated planning artifact separately if available.

## 1. Project title

**Adaptive Multi-Junction Traffic Grid Controller (AMTGC)**

## 2. Problem statement

Fixed-time traffic controllers use predetermined signal intervals even when traffic demand changes. At connected junctions, independently timed signals can also interrupt traffic progression. Pedestrian requests and emergency situations require additional control logic. This project models a coordinated two-junction controller with adaptive green intervals, a shared pedestrian arbiter, and an emergency override.

## 3. Project objectives

- Design a synthesizable-style RTL architecture for two traffic junctions.
- Control NS and EW traffic phases at each junction using finite-state machines.
- Adjust green duration according to a sampled 3-bit traffic-density value.
- Coordinate the NS green-start events of Junction A and Junction B using a programmable green-wave delay.
- Arbitrate pedestrian requests from both junctions using round-robin priority.
- Provide an emergency override that drives both junction controllers to an all-red emergency state.
- Verify the integrated behavior using a self-checking Verilog testbench and ModelSim.

## 4. System boundary and inputs/outputs

### Inputs

| Signal | Description |
|---|---|
| `clk` | Common system clock. |
| `rst` | Synchronous, active-high reset. |
| `emergency_override` | Emergency request shared by both junction controllers. |
| `ped_button_a`, `ped_button_b` | Pedestrian push-button inputs. |
| `traffic_density_a[2:0]`, `traffic_density_b[2:0]` | Encoded traffic-density inputs for the two junctions. |

### Outputs

- Six vehicle-light outputs per junction: NS green/yellow/red and EW green/yellow/red.
- Pedestrian walk, request, grant, and service-completion signals for both junctions.
- Green-wave event and status signals.
- FSM state, sampled density, and adaptive green-time values for observation and verification.

## 5. High-level architecture

```text
              Traffic density A       Traffic density B
                      |                       |
                      v                       v
                +-------------+         +-------------+
Ped button A -->| Junction A  |         | Junction B  |<-- Ped button B
                | Controller  |         | Controller  |
                +------+------+         +------+------+
                       |                       |
                       | pedestrian requests   |
                       +-----------+-----------+
                                   v
                           +---------------+
                           | Round-robin   |
                           | Pedestrian    |
                           | Arbiter       |
                           +---------------+

 Junction A NS-start ---> +---------------------+
                          | Green-wave timer    | ---> Permit to Junction B
                          +---------------------+

 Emergency override ----------------> Both junction controllers
 Clock and reset -------------------> All sequential logic
```

## 6. RTL module partitioning

| Module | Planned responsibility |
|---|---|
| `generic_timer` | Reusable timer with programmable target, start, clear, busy, count, and one-cycle done pulse. |
| `ped_arbiter` | Selects one of two pending pedestrian requests and rotates priority after the granted request is withdrawn. |
| `junction_controller` | Controls one junction's traffic phases, pedestrian service, emergency state, and adaptive green duration. |
| `amtgc_top` | Instantiates two junction controllers and shared arbitration/timing logic, and coordinates the green-wave event. |
| `amtgc_tb` | Applies stimulus and checks integrated system behavior. |

## 7. Control strategy

### Traffic phases

The integration testbench defines the following state encodings: all-red before NS, NS green, NS yellow, all-red before EW, EW green, EW yellow, pedestrian service, and emergency red. Each junction controller manages its own phase progression.

### Adaptive green time

Traffic density is represented by a 3-bit input. The controller samples the density for a green phase and calculates an interval bounded by `MIN_GREEN_TIME` and `MAX_GREEN_TIME`. The supplied integration configuration uses a minimum of 5 cycles and a maximum of 20 cycles. Density changes during an active green phase are intended to affect a later sampled phase, not retroactively change the active timer interval.

### Green-wave coordination

Junction A's NS-green-start event starts a shared timer. When the timer completes, a permit is made available to Junction B. The top-level logic holds the permit pending until Junction B consumes it. The supplied testbench configuration sets `WAVE_DELAY=4` and checks a four-clock-cycle difference between the measured A and B NS-green-start events.

### Pedestrian arbitration

Each junction asserts a pedestrian request while service is pending. The shared arbiter grants one request at a time. When the granted request is withdrawn after service completion, the arbiter rotates its priority to provide round-robin behavior under simultaneous requests.

### Emergency behavior

The emergency input is connected to both junction controllers and clears the green-wave timer/coordination state. The integration testbench checks emergency activation in multiple traffic and pedestrian phases.

## 8. Clocking and reset

The architecture uses one shared clock. The RTL reset is synchronous and active-high. The integration testbench generates a 10 ns clock period, equivalent to a 100 MHz simulation clock.

## 9. Verification plan

The supplied unified testbench is used to check:

- No simultaneous NS and EW green indications at the same junction.
- Pedestrian walk is only asserted when both vehicle directions at that junction are red.
- Green-wave timing between Junction A and Junction B.
- Adaptive green-time behavior at selected density combinations and at the maximum density limit.
- Pedestrian arbitration and repeated simultaneous request batches.
- Emergency override from selected controller states.
- Reset during active operation.
- Randomized stimulus over 500 clock cycles.

The exact test evidence and reported results are documented in `Task6_Technical_Report.md` ; fresh revised-run ModelSim evidence is pending.

## 10. Design assumptions and boundaries

- The design models two junctions, each with NS and EW vehicle phases.
- Traffic density is already encoded as a 3-bit digital value; sensor acquisition is outside this RTL project's scope.
- Both junction controllers share the same clock and reset.
- The pedestrian arbiter is shared by the two junctions.
- The green-wave requirement in the supplied verification configuration is a four-clock-cycle offset between the two NS-green-start events.
- The project demonstrates RTL simulation, not a field-tested traffic-control installation.

## 11. Implementation traceability note

This architecture plan has been prepared from the supplied RTL, integration testbench, waveform setup, and simulation transcript. It is a source-based reconstruction of the implemented architecture, not a copy of a separately supplied original Task 1 submission document.
