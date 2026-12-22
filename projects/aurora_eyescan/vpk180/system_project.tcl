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

source ../../../scripts/adi_env.tcl
source $ad_hdl_dir/projects/scripts/adi_project_xilinx.tcl
source $ad_hdl_dir/projects/scripts/adi_board.tcl

# get_env_param retrieves parameter value from the environment if exists,
# other case use the default value
#
#   Use over-writable parameters from the environment.
#
#    e.g.
#      make LANE_RATE=25.78125
#
# Parameter description:
#   LANE_RATE: Aurora 64B66B lane rate [Gbps] of the four lane link on GTM
#              quad 111 (QSFPDD3), from the 156.25 MHz RC21008A reference
#              clock: 10.3125 (default), 12.5 or 25.78125
#   QSFPDD_SIDEBAND: 1 adds the QSFPDD3 ResetL, InitMode, ModPrsL and IntL
#              pins (PL bank 711) on the PS GPIO EMIO; their package pins
#              must be set in system_constr_qsfpdd_sideband.xdc first.
#              0 (default) leaves the pins to the board and module pull-ups.

set LANE_RATE [get_env_param LANE_RATE 10.3125]
set QSFPDD_SIDEBAND [get_env_param QSFPDD_SIDEBAND 0]

adi_project aurora_eyescan_vpk180 0 [list \
  LANE_RATE $LANE_RATE \
  QSFPDD_SIDEBAND $QSFPDD_SIDEBAND \
]

adi_project_files aurora_eyescan_vpk180 [list \
  "$ad_hdl_dir/projects/common/vpk180/vpk180_system_constr.xdc" \
  "system_constr.xdc" \
  "system_top.v" ]

if {$QSFPDD_SIDEBAND == 1} {
  adi_project_files aurora_eyescan_vpk180 [list \
    "system_constr_qsfpdd_sideband.xdc" ]
  set_property verilog_define {QSFPDD_SIDEBAND} [current_fileset]
}

# the user clock is 402.8 MHz at 25.78125 Gbps
if {$LANE_RATE == 25.78125} {
  set_property strategy Performance_ExplorePostRoutePhysOpt [get_runs impl_1]
}

adi_project_run aurora_eyescan_vpk180
