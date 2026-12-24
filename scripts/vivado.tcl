# Usage: vivado -mode batch -source scripts/vivado.tcl -tclargs 4
set root [file dirname [file dirname [file normalize [info script]]]]
set dimension [lindex $argv 0]
if {$dimension ni {4 8}} { error "Expected dimension 4 or 8" }
set part xck26-sfvc784-2LV-c
set output [file join $root reports vivado-${dimension}x${dimension}]
file mkdir $output
set_param general.maxThreads 4
read_verilog -sv [list [file join $root rtl pe.sv] [file join $root rtl systolic_array.sv]]
read_xdc [file join $root constraints core.xdc]
synth_design -top systolic_array -part $part -mode out_of_context -generic D=$dimension
# Model neighboring synchronous logic at the boundary of the core.
set data_inputs [get_ports -filter {DIRECTION == IN && NAME != clk}]
set_input_delay -clock core_clk -max 1.000 $data_inputs
set_input_delay -clock core_clk -min 0.200 $data_inputs
set_output_delay -clock core_clk -max 1.000 [all_outputs]
set_output_delay -clock core_clk -min -0.200 [all_outputs]
# Model a global clock buffer in an enclosing design at a legal K26 site.
# Keep the same interface setup and hold budgets as the initial experiment.
set clock_sites [lsort -dictionary [get_sites -filter {SITE_TYPE == BUFGCE}]]
if {![llength $clock_sites]} { error "No K26 BUFGCE sites found" }
set clock_site [lindex $clock_sites [expr {[llength $clock_sites]/2}]]
set_property HD.CLK_SRC $clock_site [get_ports clk]
puts "OOC clock buffer site: $clock_site"
set meta [open [file join $output context.txt] w]
puts $meta "Vivado [version -short], part $part, D=$dimension, 10 ns, OOC, HD.CLK_SRC=$clock_site"
puts $meta "Input delay max/min +1.000/+0.200 ns, output delay max/min +1.000/-0.200 ns"
close $meta
report_utilization -file [file join $output synthesis_utilization.rpt]
report_timing_summary -report_unconstrained -file [file join $output synthesis_timing.rpt]
opt_design
place_design
phys_opt_design
route_design
report_route_status -file [file join $output route_status.rpt]
report_utilization -file [file join $output routed_utilization.rpt]
report_timing_summary -report_unconstrained -check_timing_verbose -file [file join $output routed_timing.rpt]
report_timing -delay_type max -max_paths 5 -file [file join $output worst_setup_paths.rpt]
report_timing -delay_type min -max_paths 5 -file [file join $output worst_hold_paths.rpt]
report_drc -file [file join $output routed_drc.rpt]
set setup [get_property SLACK [get_timing_paths -delay_type max -max_paths 1]]
set hold [get_property SLACK [get_timing_paths -delay_type min -max_paths 1]]
puts "RESULT dimension=$dimension part=$part target_ns=10.000 WNS=$setup WHS=$hold"
if {$setup < 0 || $hold < 0} { exit 2 }
