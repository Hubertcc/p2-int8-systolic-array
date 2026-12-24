# Time all core paths with real same-clock launch and capture registers.
set root [file dirname [file dirname [file normalize [info script]]]]
set dimension [lindex $argv 0]
if {$dimension ni {4 8 16}} { error "Expected dimension 4, 8 or 16" }
set period [lindex $argv 1]
if {$period eq ""} { set period 10 }
if {$period ni {5 10}} { error "Expected period 5 or 10 ns" }
set strategy [lindex $argv 2]
if {$strategy ne "" && $strategy ne "explore"} { error "Unexpected strategy: $strategy" }
set part xck26-sfvc784-2LV-c
set label registered-${dimension}x${dimension}
if {$dimension == 16} { append label -${period}ns }
if {$strategy ne ""} { append label -$strategy }
set output [file join $root reports $label]
file mkdir $output
set_param general.maxThreads 4
read_verilog -sv [list [file join $root rtl pe.sv] [file join $root rtl systolic_array.sv] [file join $root scripts timing_harness.sv]]
set xdc [file join $output run_clock.xdc]
set config [open $xdc w]
puts $config "create_clock -name core_clk -period $period \[get_ports clk\]"
close $config
read_xdc $xdc
synth_design -top timing_harness -part $part -mode out_of_context -generic D=$dimension
# These paths stop at the fixture's OUTER boundary, beyond the launch/capture registers.
# All launch -> core, core -> core, and core -> capture paths remain timed.
set external_in [get_ports -filter {DIRECTION == IN && NAME != clk}]
set external_out [all_outputs]
set_input_delay -clock core_clk -min 0 $external_in
set_input_delay -clock core_clk -max 0 $external_in
set_output_delay -clock core_clk -min 0 $external_out
set_output_delay -clock core_clk -max 0 $external_out
set_false_path -from $external_in
set_false_path -to $external_out
report_utilization -hierarchical -file [file join $output synthesis_utilization.rpt]
report_timing_summary -report_unconstrained -file [file join $output synthesis_timing.rpt]
opt_design
if {$strategy eq "explore"} {
    place_design -directive Explore
    phys_opt_design -directive AggressiveExplore
    route_design -directive Explore
    phys_opt_design -directive AggressiveExplore
} else {
    place_design
    phys_opt_design
    route_design
}
if {$dimension == 16} {
    file mkdir [file join $root build]
    write_checkpoint -force [file join $root build $label.dcp]
}
report_route_status -file [file join $output route_status.rpt]
report_utilization -hierarchical -file [file join $output routed_utilization.rpt]
report_timing_summary -report_unconstrained -check_timing_verbose -file [file join $output routed_timing.rpt]
report_timing -delay_type max -max_paths 5 -file [file join $output worst_setup_paths.rpt]
report_timing -delay_type min -max_paths 5 -file [file join $output worst_hold_paths.rpt]
report_drc -file [file join $output routed_drc.rpt]
set setup [get_property SLACK [get_timing_paths -delay_type max -max_paths 1]]
set hold [get_property SLACK [get_timing_paths -delay_type min -max_paths 1]]
puts "RESULT registered dimension=$dimension part=$part target_ns=$period WNS=$setup WHS=$hold"
if {$setup < 0 || $hold < 0} { exit 2 }
