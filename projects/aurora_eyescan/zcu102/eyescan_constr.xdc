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

# Statistical eye-scan settings of the Aurora transceivers.
#
# The Aurora core generates its GTs with the eye scan off and all masks 0.
# Enable the eye scan and the error detection, ignore the qualifier and
# compare the 32 bits of the RX internal data path (RX_DATA_WIDTH 32,
# RX_INT_DATAWIDTH 1), ES_SDATA_MASK bits [79:48], as for the GTs of
# util_adxcvr. The GTs are inside the Aurora IP, a black box in synthesis,
# so this file is used in implementation only.

set_property ES_EYE_SCAN_EN TRUE [get_cells -hier -filter {REF_NAME == GTHE4_CHANNEL && NAME =~ *aurora_*}]
set_property ES_ERRDET_EN TRUE [get_cells -hier -filter {REF_NAME == GTHE4_CHANNEL && NAME =~ *aurora_*}]

set_property ES_QUAL_MASK0 16'hFFFF [get_cells -hier -filter {REF_NAME == GTHE4_CHANNEL && NAME =~ *aurora_*}]
set_property ES_QUAL_MASK1 16'hFFFF [get_cells -hier -filter {REF_NAME == GTHE4_CHANNEL && NAME =~ *aurora_*}]
set_property ES_QUAL_MASK2 16'hFFFF [get_cells -hier -filter {REF_NAME == GTHE4_CHANNEL && NAME =~ *aurora_*}]
set_property ES_QUAL_MASK3 16'hFFFF [get_cells -hier -filter {REF_NAME == GTHE4_CHANNEL && NAME =~ *aurora_*}]
set_property ES_QUAL_MASK4 16'hFFFF [get_cells -hier -filter {REF_NAME == GTHE4_CHANNEL && NAME =~ *aurora_*}]
set_property ES_QUAL_MASK5 16'hFFFF [get_cells -hier -filter {REF_NAME == GTHE4_CHANNEL && NAME =~ *aurora_*}]
set_property ES_QUAL_MASK6 16'hFFFF [get_cells -hier -filter {REF_NAME == GTHE4_CHANNEL && NAME =~ *aurora_*}]
set_property ES_QUAL_MASK7 16'hFFFF [get_cells -hier -filter {REF_NAME == GTHE4_CHANNEL && NAME =~ *aurora_*}]
set_property ES_QUAL_MASK8 16'hFFFF [get_cells -hier -filter {REF_NAME == GTHE4_CHANNEL && NAME =~ *aurora_*}]
set_property ES_QUAL_MASK9 16'hFFFF [get_cells -hier -filter {REF_NAME == GTHE4_CHANNEL && NAME =~ *aurora_*}]

set_property ES_SDATA_MASK0 16'hFFFF [get_cells -hier -filter {REF_NAME == GTHE4_CHANNEL && NAME =~ *aurora_*}]
set_property ES_SDATA_MASK1 16'hFFFF [get_cells -hier -filter {REF_NAME == GTHE4_CHANNEL && NAME =~ *aurora_*}]
set_property ES_SDATA_MASK2 16'hFFFF [get_cells -hier -filter {REF_NAME == GTHE4_CHANNEL && NAME =~ *aurora_*}]
set_property ES_SDATA_MASK3 16'h0000 [get_cells -hier -filter {REF_NAME == GTHE4_CHANNEL && NAME =~ *aurora_*}]
set_property ES_SDATA_MASK4 16'h0000 [get_cells -hier -filter {REF_NAME == GTHE4_CHANNEL && NAME =~ *aurora_*}]
set_property ES_SDATA_MASK5 16'hFFFF [get_cells -hier -filter {REF_NAME == GTHE4_CHANNEL && NAME =~ *aurora_*}]
set_property ES_SDATA_MASK6 16'hFFFF [get_cells -hier -filter {REF_NAME == GTHE4_CHANNEL && NAME =~ *aurora_*}]
set_property ES_SDATA_MASK7 16'hFFFF [get_cells -hier -filter {REF_NAME == GTHE4_CHANNEL && NAME =~ *aurora_*}]
set_property ES_SDATA_MASK8 16'hFFFF [get_cells -hier -filter {REF_NAME == GTHE4_CHANNEL && NAME =~ *aurora_*}]
set_property ES_SDATA_MASK9 16'hFFFF [get_cells -hier -filter {REF_NAME == GTHE4_CHANNEL && NAME =~ *aurora_*}]
