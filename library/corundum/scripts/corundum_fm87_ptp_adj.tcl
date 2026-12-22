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


# F-tile PTP routing delay adjust ROM in ethernet_fm87.v (UG 683023 4.4.10).
# The values exist only after the fit, so the ROM is patched with
# quartus_cdb --update_mif and the assembler rerun, leaving routing untouched.

set corundum_fm87_ptp_adj_mif ethernet_fm87_ptp_adj.mif

# words: "FTRA" marker, lane count, TX lanes 0-3, RX lanes 0-3 (signed fs)
proc corundum_fm87_ptp_adj_write_mif {file words} {
  set fd [open $file w]
  puts $fd "WIDTH=32;\nDEPTH=16;\nADDRESS_RADIX=UNS;\nDATA_RADIX=HEX;\nCONTENT BEGIN"
  for {set i 0} {$i < 16} {incr i} {
    set w [expr {$i < [llength $words] ? [lindex $words $i] : 0}]
    puts $fd [format "  %d : %08X;" $i [expr {$w & 0xFFFFFFFF}]]
  }
  puts $fd "END;"
  close $fd
}

# ptp_hw_adv_adj.tcl (from eth_f_ptp_report_dl_path_delay.tcl) holds
# "set IP0_TX<lane>_ROUTING_ADJ <ns>" and the RX equivalent per lane
proc corundum_fm87_ptp_adj_words {text lanes} {
  set words [list 0x46545241 $lanes]
  foreach dir {TX RX} {
    for {set l 0} {$l < 4} {incr l} {
      if {$l >= $lanes} {
        lappend words 0
      } elseif {[regexp "set IP0_${dir}${l}_ROUTING_ADJ\\s+(\[-0-9.eE+\]+)" $text -> ns]} {
        lappend words [expr {round($ns * 1e6)}]
      } else {
        error "ptp_hw_adv_adj.tcl has no IP0_${dir}${l}_ROUTING_ADJ"
      }
    }
  }
  return $words
}

proc corundum_fm87_ptp_adj_init {} {
  global corundum_fm87_ptp_adj_mif
  corundum_fm87_ptp_adj_write_mif $corundum_fm87_ptp_adj_mif {}
}

proc corundum_fm87_ptp_adj_update {project lanes} {
  global corundum_fm87_ptp_adj_mif quartus

  set script [glob ip/system_bd/system_bd_corundum_eth/eth_f_*/synth/eth_f_ptp_report_dl_path_delay.tcl]
  file copy -force $script .
  exec $quartus(binpath)quartus_sta -t [file tail $script] $project >@ stdout 2>@ stderr

  set fd [open ptp_hw_adv_adj.tcl r]
  set words [corundum_fm87_ptp_adj_words [read $fd] $lanes]
  close $fd
  corundum_fm87_ptp_adj_write_mif $corundum_fm87_ptp_adj_mif $words
  puts "PTP routing adjust (fs): [lrange $words 2 end]"

  exec $quartus(binpath)quartus_cdb $project --update_mif >@ stdout 2>@ stderr
  exec $quartus(binpath)quartus_asm $project >@ stdout 2>@ stderr
}
