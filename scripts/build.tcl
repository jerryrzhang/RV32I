# build.tcl: Vivado non-project build, RTL -> bitstream.
#
# Called by the Makefile from inside build/:
#   vivado -mode batch -source ../scripts/build.tcl -tclargs <part> <top> <out_dir>
#
# Reads rtl/*.v, rtl/*.sv, constraints/*.xdc and mem/*.mem relative to the repo root.

if {[llength $argv] != 3} {
    error "usage: -tclargs <part> <top> <out_dir>"
}
lassign $argv part top outDir

set here [file dirname [file normalize [info script]]]
set root [file normalize $here/..]
set rpt  $outDir/reports
set dcp  $outDir/checkpoints
file mkdir $rpt $dcp

# Fail early, e.g. on an XDC line that matches no port.
set_msg_config -severity {CRITICAL WARNING} -new_severity ERROR

# ---- Sources ----
set v  [glob -nocomplain $root/rtl/*.v]
set sv [glob -nocomplain $root/rtl/*.sv]
if {[llength $v]}  { read_verilog $v }
if {[llength $sv]} { read_verilog -sv $sv }
foreach f [glob -nocomplain $root/constraints/*.xdc] { read_xdc $f }
# Memory init files for $readmemh, added so synthesis finds them by name.
set mem [glob -nocomplain $root/mem/*.mem]
if {[llength $mem]} { read_mem $mem }

# ---- Synthesis ----
synth_design -top $top -part $part
write_checkpoint -force $dcp/post_synth
report_utilization    -file $rpt/post_synth_util.rpt
report_timing_summary -file $rpt/post_synth_timing_summary.rpt

# ---- Implementation ----
opt_design
place_design
phys_opt_design
write_checkpoint -force $dcp/post_place
route_design
write_checkpoint -force $dcp/post_route

# ---- Reports ----
report_timing_summary -file $rpt/timing_summary.rpt -rpx $rpt/timing_summary.rpx
report_timing -max_paths 10 -path_type full -sort_by slack -file $rpt/worst_paths.rpt
report_utilization               -file $rpt/util.rpt
report_utilization -hierarchical -file $rpt/util_hier.rpt
report_clock_utilization         -file $rpt/clock_util.rpt
report_methodology               -file $rpt/methodology.rpt
report_drc                       -file $rpt/drc.rpt
report_power                     -file $rpt/power.rpt

# ---- Timing check ----
set wns [get_property SLACK [get_timing_paths -max_paths 1 -nworst 1 -setup]]
set whs [get_property SLACK [get_timing_paths -max_paths 1 -nworst 1 -hold]]
if {$wns eq ""} {
    error "No timing paths found. Is the clock constrained? Was the design optimised away?"
}
set period [get_property PERIOD [lindex [get_clocks] 0]]
puts [format "TIMING: WNS = %.3f ns, WHS = %.3f ns, est. Fmax = %.1f MHz" \
          $wns $whs [expr {1000.0 / ($period - $wns)}]]
if {$wns < 0 || $whs < 0} {
    error "Timing not met."
}

write_bitstream -force $outDir/$top.bit
