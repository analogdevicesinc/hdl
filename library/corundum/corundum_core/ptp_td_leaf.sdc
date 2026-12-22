# Copyright (c) 2019-2023 Alex Forencich
# Copyright (C) 2026 Analog Devices, Inc.
#
# Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the "Software"), to deal
# in the Software without restriction, including without limitation the rights
# to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
# copies of the Software, and to permit persons to whom the Software is
# furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in
# all copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
# LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
# OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
# THE SOFTWARE.

# Quartus Pro port of Corundum's fpga/lib/eth/syn/vivado/ptp_td_leaf.tcl.
# set_max_delay -datapath_only becomes set_data_delay and set_bus_skew becomes
# set_max_skew; Quartus analyzes both on paths cut by set_clock_groups, so
# they keep these crossings bounded under the project's asynchronous groups.
# Bounds are the Vivado ones: ptp_clk is the Vivado input_clk, clk the
# output_clk, and sample_clk the clock of sample_update_reg.

# Optional crossings (the Vivado -quiet ones) are skipped when their
# synchronizer registers do not exist; the others warn on a mismatch.
proc ptp_td_leaf_cdc {optional from to delay_period {skew_period {}}} {
  if {$optional && ([get_collection_size [get_registers -nowarn $from]] == 0 ||
                    [get_collection_size [get_registers -nowarn $to]] == 0)} {
    return
  }
  set_data_delay -from [get_registers $from] -to [get_registers $to] \
    -get_value_from_clock_period $delay_period -value_multiplier 1.0
  if {$skew_period ne {}} {
    set_max_skew -from [get_keepers $from] -to [get_keepers $to] \
      -get_skew_value_from_clock_period $skew_period -skew_value_multiplier 1.0
  }
}

proc constrain_ptp_td_leaf_inst {inst} {
  puts "Inserting timing constraints for ptp_td_leaf instance $inst"

  # TD data sync, ptp_clk -> clk
  ptp_td_leaf_cdc 0 "$inst|td_tdata_reg\[*\]" "$inst|dst_td_tdata_reg\[*\]" dst_clock_period src_clock_period
  ptp_td_leaf_cdc 0 "$inst|td_tid_reg\[*\]" "$inst|dst_td_tid_reg\[*\]" dst_clock_period src_clock_period
  ptp_td_leaf_cdc 1 "$inst|td_sync_reg" "$inst|td_sync_sync1_reg" src_clock_period

  # timestamp sync, ptp_clk -> clk
  ptp_td_leaf_cdc 0 "$inst|src_ns_reg\[*\]" "$inst|src_ns_sync_reg\[*\]" dst_clock_period src_clock_period

  # sample clock: ptp_clk -> sample_clk and clk -> sample_clk
  ptp_td_leaf_cdc 1 "$inst|src_sync_reg" "$inst|src_sync_sample_sync1_reg" src_clock_period
  ptp_td_leaf_cdc 1 "$inst|dst_sync_reg" "$inst|dst_sync_sample_sync1_reg" src_clock_period

  # sample update sync, sample_clk -> clk
  ptp_td_leaf_cdc 1 "$inst|sample_update_reg" "$inst|sample_update_sync1_reg" src_clock_period
  ptp_td_leaf_cdc 1 "$inst|sample_acc_out_reg\[*\]" "$inst|sample_acc_sync_reg\[*\]" src_clock_period dst_clock_period

  # timestamp transfer sync, ptp_clk -> clk
  ptp_td_leaf_cdc 1 "$inst|src_sync_reg" "$inst|src_sync_sync1_reg" src_clock_period
  ptp_td_leaf_cdc 1 "$inst|src_marker_reg" "$inst|src_marker_sync1_reg" src_clock_period
}
