###############################################################################
## Copyright (C) 2026 Analog Devices, Inc. All rights reserved.
### SPDX short identifier: ADIBSD
###############################################################################

# up_clk <-> device_clk crossings: every sync_bits first stage, standalone or
# inside a sync_data/sync_event, and the sync_data hold registers. Anchored on
# the inner instance names, which don't depend on the Platform Designer name.
set_false_path -to [get_registers -nowarn {*|i_regmap|*cdc_sync_stage1[*]}]
set_false_path -to [get_registers -nowarn {*|i_bsync_gen|*cdc_sync_stage1[*]}]
set_false_path \
  -from [get_registers -nowarn {*|i_regmap|*cdc_hold[*]}] \
  -to   [get_registers -nowarn {*|i_regmap|*out_data[*]}]

# The ADF4030 aligns BSYNC to the pad, not to a known device_clk phase, so
# there is no meaningful input delay; the I/O register keeps the capture
# point fixed from build to build
set_false_path -to [get_registers -nowarn {*|i_bsync_gen|*bsync_ioreg}]
