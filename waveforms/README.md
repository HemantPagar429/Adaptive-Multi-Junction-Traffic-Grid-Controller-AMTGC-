# Waveform evidence (pending fresh ModelSim run)

`do sim/run_sim.do` creates an AMTGC WLF file. Save fresh PNG screenshots from
that simulation with time scale and visible signal names:
- 01_complete_system.png: both junction lights, FSMs, reset and clock.
- 02_adaptive_green_wave.png: density, sampled value, green time and A/B start edges four clocks apart.
- 03_emergency_reset.png: override and all-red response; active reset.
- 04_pedestrian_fairness.png: request, grant, walk, completion and reference priority.
- 05_final_transcript.png: real final summary and PASS.
The Icarus VCD can be viewed separately with GTKWave; it is not ModelSim evidence.
