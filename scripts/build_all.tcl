# Author: Jacob Yakubisin Spring 2027

# Lives in Desktop/github/ZCU104_Splicer_Hardware/scripts
set here    [file dirname [file normalize [info script]]]
set github  [file normalize $here/../..]
set desktop [file normalize $here/../../..]
set pynq    $github/PYNQ/boards

# *************************************************************************** #
# ****** UPDATE THIS PART OF THE SCRIPT WITH THE IPS YOU WANT TO USE ******** #

# Module name, vendor (both as base_master_v1.tcl expects) and RTL file name
set ips {
    frame_assembler     xilinx.com  frame_assembler
    quadrant_switcher   user.org    splicer_master_v1
    skew_buttons        xilinx.com  skew_buttons
    splicer_gpio_config xilinx.com  splicer_gpio_config_master
}
# *************************************************************************** #

# Each build runs in its own Vivado process; any failure stops this script
proc run_vivado {script args} {
    exec vivado -mode batch -nojournal -nolog -source $script {*}$args >@stdout 2>@stderr
}

# 1. PYNQ HLS IP (build_ip.tcl uses relative paths, so run it from its folder)
set start_dir [pwd]
cd $pynq/ZCU104/base
run_vivado build_ip.tcl
cd $start_dir

# 2. Splicer IP
set repo_paths [list $pynq/ip]
foreach {top vendor rtl} $ips {
    run_vivado $here/package_ip.tcl -tclargs $top $vendor $rtl
    lappend repo_paths $desktop/ip/$top
}

# 3. Project for base_master_v1.tcl (left open on purpose)
file mkdir $desktop/projects
create_project base $desktop/projects/base -part xczu7ev-ffvc1156-2-e -force
set_property board_part xilinx.com:zcu104:part0:1.1 [current_project]
set_property ip_repo_paths $repo_paths [current_project]
update_ip_catalog

puts "Ready. Now run: source $here/<block design script>.tcl"