###############################################################################
## Copyright (C) 2026 Analog Devices, Inc. All rights reserved.
## Short identifier: ADIBSD
##
## Redistribution and use in source and binary forms, with or without modification,
## are permitted provided that the following conditions are met:
##     - Redistributions of source code must retain the above copyright
##       notice, this list of conditions and the following disclaimer.
##     - Redistributions in binary form must reproduce the above copyright
##       notice, this list of conditions and the following disclaimer in
##       the documentation and/or other materials provided with the
##       distribution.
##     - Neither the name of Analog Devices, Inc. nor the names of its
##       contributors may be used to endorse or promote products derived
##       from this software without specific prior written permission.
##     - The use of this software may or may not infringe the patent rights
##       of one or more patent holders. This license does not release you
##       from the requirement that you obtain separate licenses from these
##       patent holders to use this software.
##     - Use of the software either in source or binary form, must be run
##       on or directly connected to an Analog Devices Inc. component.
##
## THIS SOFTWARE IS PROVIDED BY ANALOG DEVICES "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES,
## INCLUDING, BUT NOT LIMITED TO, NON-INFRINGEMENT, MERCHANTABILITY AND FITNESS FOR A
## PARTICULAR PURPOSE ARE DISCLAIMED.
##
## IN NO EVENT SHALL ANALOG DEVICES BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
## EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, INTELLECTUAL PROPERTY
## RIGHTS, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR
## BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT,
## STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF
## THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
###############################################################################

set up_clk [get_clocks -of_objects [get_ports s_axi_aclk]]
set user_clk [get_clocks -of_objects [get_ports user_clk]]

set_property ASYNC_REG TRUE \
  [get_cells -hier {*cdc_sync_stage1_reg*}] \
  [get_cells -hier {*cdc_sync_stage2_reg*}] \
  [get_cells -hier {user_reset_pb_reg*}]

# event counters, Gray coded

set_max_delay -datapath_only \
  -from [get_cells -hier -filter {NAME =~ *i_sync_gray_*/cdc_sync_stage0_reg* && IS_SEQUENTIAL}] \
  -to [get_cells -hier -filter {NAME =~ *i_sync_gray_*/cdc_sync_stage1_reg* && IS_SEQUENTIAL}] \
  [get_property -min PERIOD $user_clk]

# status levels into up_clk, pma_init into init_clk, payload enable into user_clk

set_false_path \
  -to [get_cells -hier -filter {NAME =~ *i_sync_bits_*/cdc_sync_stage1_reg* && IS_SEQUENTIAL}]

# payload error inject event, GT PRBS counter reset and force error events

set_false_path \
  -to [get_cells -hier -filter {NAME =~ *i_sync_event_*/i_sync_*/cdc_sync_stage1_reg* && IS_SEQUENTIAL}]

set_false_path \
  -from [get_cells -hier -filter {NAME =~ *i_sync_event_gt_prbs/cdc_hold_reg* && IS_SEQUENTIAL}]

# reset_pb: asynchronous assertion, synchronous release in user_clk

set_false_path \
  -from [get_cells -hier -filter {NAME =~ *up_reset_pb_hold_reg && IS_SEQUENTIAL}] \
  -to [get_cells -hier -filter {NAME =~ *user_reset_pb_reg* && IS_SEQUENTIAL}]
