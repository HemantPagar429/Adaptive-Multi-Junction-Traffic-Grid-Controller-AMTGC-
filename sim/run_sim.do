# Execute from repository root: do sim/run_sim.do
onerror {quit -code 1}
file mkdir logs
file mkdir waveforms
transcript file logs/modelsim_transcript.txt
transcript on
if {![file exists work]} {vlib work}
vmap work work
vlog -sv -work work rtl/generic_timer.v rtl/ped_arbiter.v rtl/junction_controller.v rtl/amtgc_top.v tb/ped_arbiter_tb.v tb/amtgc_tb.v
vsim -onfinish stop -voptargs=+acc work.ped_arbiter_tb
run -all
if {[examine -radix unsigned sim:/ped_arbiter_tb/verification_passed] ne "1"} {quit -code 1}
quit -sim
vsim -onfinish stop -voptargs=+acc -wlf waveforms/amtgc.wlf work.amtgc_tb
log -r /*
# GUI-only wave configuration; batch mode can still produce WLF evidence.
if {[batch_mode] == 0} {do sim/amtgc_wave.do}
run -all
if {[examine -radix unsigned sim:/amtgc_tb/verification_passed] ne "1"} {quit -code 1}
transcript off
# Leave GUI session open for waveform captures.
if {[batch_mode]} {quit -code 0}
