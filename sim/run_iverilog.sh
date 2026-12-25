#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p logs waveforms
build=$(mktemp -d)
trap 'rm -rf "$build"' EXIT
{
  iverilog -V
  iverilog -g2012 -s ped_arbiter_tb -o "$build/arbiter" rtl/ped_arbiter.v tb/ped_arbiter_tb.v
  vvp "$build/arbiter"
  iverilog -g2012 -s amtgc_tb -o "$build/system" rtl/*.v tb/amtgc_tb.v
  vvp "$build/system" +vcd
} 2>&1 | tee logs/iverilog_transcript.txt
