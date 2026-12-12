###############################################################################
## Copyright (C) 2026 Analog Devices, Inc. All rights reserved.
### SPDX short identifier: ADIBSD
###############################################################################

# The register map (axi clock) configures the core (hsci_pclk) only while the
# core is idle, as the Xilinx constraints assume
set_false_path \
  -from [get_registers -nowarn {*|hsci_master_top|*O.*}] \
  -to   [get_registers -nowarn {*|hsci_master_top|hsci_mcore|*}]

# Core status read back through the register map into the axi clock domain
set_false_path \
  -from [get_registers -nowarn {*|hsci_master_top|hsci_mcore|*}] \
  -to   [get_registers -nowarn {*|hsci_master_top|hsci_master_axi_slave|*}]

# pulse_sync toggle synchronizer
set_false_path -to [get_registers -nowarn {*|hsci_master_top|sync_run|t_d[0]}]
