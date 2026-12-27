# Author: Jacob Yakubisin Spring 2027

# Usage: vivado -mode batch -source package_ip.tcl -tclargs <top> <vendor> ?<rtl_name>?
# <rtl_name> is the source file name without extension (defaults to <top>)
if {$argc < 2 || $argc > 3} { error "Usage: -tclargs <top> <vendor> ?<rtl_name>?" }
lassign $argv top vendor rtl
if {$rtl eq ""} { set rtl $top }
set part "xczu7ev-ffvc1156-2-i"

# This script lives in root/github/ZCU104_Splicer_Hardware/scripts
set here    [file dirname [file normalize [info script]]]
set repo    [file normalize $here/..]
set root    [file normalize $here/../../..]
set proj    $root/projects/${top}_pkg
set ip      $root/ip/$top

# Skip IP that already has a folder
if {[file isdirectory $ip]} {
    puts "Skipping $top: $ip already exists"
    exit 0
}

# Find the source file (.sv or .v)
set src [glob -nocomplain $repo/src/$rtl.sv $repo/src/$rtl.v]
if {[llength $src] != 1} { error "Need exactly one of $rtl.sv or $rtl.v in $repo/src" }

file mkdir $proj $ip/src

# If packaging fails, remove the new IP folder so the next run retries it
if {[catch {
    file copy -force [lindex $src 0] $ip/src/

    create_project ${top}_pkg $proj -part $part -force
    add_files $ip/src/[file tail [lindex $src 0]]
    set_property top $top [current_fileset]
    update_compile_order -fileset sources_1
    if {[get_property top [current_fileset]] ne $top} {
        error "Module '$top' not found in [lindex $src 0]"
    }

    ipx::package_project -root_dir $ip -vendor $vendor -library user -force

    # Tie the AXI interfaces to clk
    set core [ipx::current_core]
    foreach bus {s_axi m_axi} {
        if {[llength [ipx::get_bus_interfaces $bus -of_objects $core]]} {
            ipx::associate_bus_interfaces -busif $bus -clock clk $core
        }
    }
    ipx::update_checksums $core
    ipx::save_core $core
    close_project
    puts "Packaged $top into $ip"
} msg opts]} {
    file delete -force $ip
    return -options $opts $msg
}