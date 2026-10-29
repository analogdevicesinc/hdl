###############################################################################
## Copyright (C) 2020-2023, 2026 Analog Devices, Inc. All rights reserved.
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

set script_dir [file dirname [info script]]

source "$script_dir/util_cdc_constr.tcl"

set_false_path -from [get_registers *i_dev_if|up_enable_int*] -to [get_registers *i_dev_if|enable_up_m1*]
set_false_path -from [get_registers *i_dev_if|up_txnrx_int*]  -to [get_registers *i_dev_if|txnrx_up_m1*]
set_false_path -from [get_registers *up_xfer_cntrl:i_xfer_tdd_control|d_xfer_toggle*]   -to [get_registers *up_xfer_cntrl:i_xfer_tdd_control|up_xfer_state_m1*]
set_false_path -from [get_registers *up_xfer_cntrl:i_xfer_tdd_control|up_xfer_toggle*]  -to [get_registers *up_xfer_cntrl:i_xfer_tdd_control|d_xfer_toggle_m1*]
set_false_path -from [get_registers *up_xfer_cntrl:i_xfer_tdd_control|up_xfer_data*]    -to [get_registers *up_xfer_cntrl:i_xfer_tdd_control|d_data_cntrl*]

util_cdc_sync_bits_constr {*|sync_bits:i_rx1_ctrl_sync}
util_cdc_sync_bits_constr {*|sync_bits:i_tx1_ctrl_sync}
util_cdc_sync_bits_constr {*|sync_bits:i_mssi_sync}
util_cdc_sync_bits_constr {*|sync_bits:i_mcs_sync_in}

util_cdc_sync_bits_constr {*|sync_bits:i_rate_sync_in}
util_cdc_sync_bits_constr {*|sync_bits:i_transfer_sync_in}

# MCS request and MSSI sync inputs, sampled on ref_clk
set_false_path -to [get_registers *axi_adrv9001_sync:i_sync|request_m1]
set_false_path -to [get_registers *axi_adrv9001_sync:i_sync|mssi_sync_in_d]

set_false_path -from [get_registers *axi_adrv9001_sync_ctrl:*|up_xfer_cntrl:i_xfer|d_xfer_toggle*]  -to [get_registers *axi_adrv9001_sync_ctrl:*|up_xfer_cntrl:i_xfer|up_xfer_state_m1*]
set_false_path -from [get_registers *axi_adrv9001_sync_ctrl:*|up_xfer_cntrl:i_xfer|up_xfer_toggle*] -to [get_registers *axi_adrv9001_sync_ctrl:*|up_xfer_cntrl:i_xfer|d_xfer_toggle_m1*]
set_false_path -from [get_registers *axi_adrv9001_sync_ctrl:*|up_xfer_cntrl:i_xfer|up_xfer_data*]   -to [get_registers *axi_adrv9001_sync_ctrl:*|up_xfer_cntrl:i_xfer|d_data_cntrl*]

set_false_path -from [get_registers *axi_adrv9001_sync:i_sync|transfer_busy] -to [get_registers *axi_adrv9001_core:i_core|adc_*_transfer_sync_d1]
set_false_path -from [get_registers *axi_adrv9001_sync:i_sync|transfer_busy] -to [get_registers *axi_adrv9001_core:i_core|dac_*_transfer_sync_d1]
