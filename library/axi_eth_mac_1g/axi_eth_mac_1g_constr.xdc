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

# configuration synchronizers (processor to gmii clock)

set_property ASYNC_REG TRUE [get_cells -hier -filter {name =~ *gmii_*_m_reg*}]

set_false_path -to [get_cells -hier -filter {name =~ *gmii_*_m_reg[0]* && IS_SEQUENTIAL}]
set_false_path -to [get_cells -hier -filter {name =~ *gmii_speed_m_reg[1]* && IS_SEQUENTIAL}]

# async fifo pointers (axis_async_fifo)

set_property ASYNC_REG TRUE [get_cells -hier -filter {name =~ *_ptr_gray_sync*_reg_reg*}]
set_property ASYNC_REG TRUE [get_cells -hier -filter {name =~ *wr_ptr_commit_sync_reg_reg*}]
set_property ASYNC_REG TRUE [get_cells -hier -filter {name =~ *wr_ptr_update_*sync*_reg_reg*}]
set_property ASYNC_REG TRUE [get_cells -hier -filter {name =~ *_rst_sync*_reg_reg*}]

# the gray msb equals the binary msb, synthesis may source it from *_ptr_reg

set_max_delay -datapath_only \
  -from [get_cells -hier -filter {(name =~ *wr_ptr_gray_reg_reg* || name =~ *wr_ptr_reg_reg*) && IS_SEQUENTIAL}] \
  -to [get_cells -hier -filter {name =~ *wr_ptr_gray_sync1_reg_reg* && IS_SEQUENTIAL}] 8.000
set_max_delay -datapath_only \
  -from [get_cells -hier -filter {(name =~ *rd_ptr_gray_reg_reg* || name =~ *rd_ptr_reg_reg*) && IS_SEQUENTIAL}] \
  -to [get_cells -hier -filter {name =~ *rd_ptr_gray_sync1_reg_reg* && IS_SEQUENTIAL}] 8.000
set_max_delay -datapath_only \
  -from [get_cells -hier -filter {name =~ *wr_ptr_sync_commit_reg_reg* && IS_SEQUENTIAL}] \
  -to [get_cells -hier -filter {name =~ *wr_ptr_commit_sync_reg_reg* && IS_SEQUENTIAL}] 8.000

set_false_path -to [get_cells -hier -filter {name =~ *wr_ptr_update_sync1_reg_reg && IS_SEQUENTIAL}]
set_false_path -to [get_cells -hier -filter {name =~ *wr_ptr_update_ack_sync1_reg_reg && IS_SEQUENTIAL}]

set_false_path -to [get_cells -hier -filter {name =~ *_rst_sync2_reg_reg && IS_SEQUENTIAL}]
set_false_path -to [get_pins -hier -filter {name =~ *_rst_sync*_reg_reg/PRE}]
