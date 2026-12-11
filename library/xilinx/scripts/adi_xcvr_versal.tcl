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

# Returns the GT type name for an ADI transceiver type code.
# Parameter description:
#   xcvr_type : 11 (GTY), 12 (GTYP) or 13 (GTM)
# Returns: GTY, GTYP or GTM. Raises an error for any other value.
proc versal_xcvr_gt_type {xcvr_type} {
  switch -- $xcvr_type {
    11 {return GTY}
    12 {return GTYP}
    13 {return GTM}
    default {error "Unsupported Versal transceiver type '$xcvr_type'. Must be 11 (GTY), 12 (GTYP) or 13 (GTM)."}
  }
}

# Splits the used quads of a util_adxcvr into Wizard instances.
# Parameter description:
#   rx_groups : list of slot lists, one per RX link (slot = quad * 4 + channel)
#   tx_groups : list of slot lists, one per TX link
#   non_consecutive : 1 to give every quad its own Wizard
# Returns: List of dicts in ascending first-quad order, with keys
#   quads, rx_lanes, tx_lanes (lanes per quad), rx_slots, tx_slots (slots in
#   Wizard lane order), rx_group, tx_group (link index or -1) and
#   rx_master, tx_master (1 if the Wizard holds the lowest quad of its link).
proc versal_xcvr_partition {rx_groups tx_groups non_consecutive} {
  set lanes_per_quad 4

  foreach dir {rx tx} {
    set groups [set ${dir}_groups]
    set chans_$dir [dict create]
    set link_$dir  [dict create]
    set first_$dir [dict create]
    for {set g 0} {$g < [llength $groups]} {incr g} {
      foreach slot [lindex $groups $g] {
        set q [expr {$slot / $lanes_per_quad}]
        dict lappend chans_$dir $q [expr {$slot % $lanes_per_quad}]
        if {[dict exists [set link_$dir] $q] && [dict get [set link_$dir] $q] != $g} {
          error "Quad $q is shared by two [string toupper $dir] links."
        }
        dict set link_$dir $q $g
        if {![dict exists [set first_$dir] $g] || $q < [dict get [set first_$dir] $g]} {
          dict set first_$dir $g $q
        }
      }
    }
    set lanes_$dir [dict create]
    dict for {q chans} [set chans_$dir] {
      set chans [lsort -integer $chans]
      set expected {}
      for {set i 0} {$i < [llength $chans]} {incr i} {lappend expected $i}
      if {$chans ne $expected} {
        error "Used [string toupper $dir] channels of quad $q must start at 0 and be contiguous (got $chans)."
      }
      dict set lanes_$dir $q [llength $chans]
    }
  }

  set quads [lsort -integer -unique [concat [dict keys $lanes_rx] [dict keys $lanes_tx]]]

  set runs {}
  set run {}
  foreach q $quads {
    if {[llength $run] > 0} {
      set p [lindex $run end]
      set split [expr {$non_consecutive || $q != $p + 1}]
      foreach dir {rx tx} {
        set lp [expr {[dict exists [set lanes_$dir] $p] ? [dict get [set lanes_$dir] $p] : 0}]
        set lq [expr {[dict exists [set lanes_$dir] $q] ? [dict get [set lanes_$dir] $q] : 0}]
        if {$lp > 0 && $lp < $lanes_per_quad} {set split 1}
        if {$lp == 0 && $lq > 0} {set split 1}
        if {$lp > 0 && $lq > 0 && [dict get [set link_$dir] $p] != [dict get [set link_$dir] $q]} {
          set split 1
        }
      }
      if {$split} {
        lappend runs $run
        set run {}
      }
    }
    lappend run $q
  }
  if {[llength $run] > 0} {
    lappend runs $run
  }

  set result {}
  foreach run $runs {
    set wiz [dict create quads $run]
    foreach dir {rx tx} {
      set lanes {}
      set slots {}
      set group -1
      set master 0
      foreach q $run {
        set n [expr {[dict exists [set lanes_$dir] $q] ? [dict get [set lanes_$dir] $q] : 0}]
        lappend lanes $n
        for {set c 0} {$c < $n} {incr c} {
          lappend slots [expr {$q * $lanes_per_quad + $c}]
        }
        if {$n > 0} {
          set group [dict get [set link_$dir] $q]
          if {$q == [dict get [set first_$dir] $group]} {set master 1}
        }
      }
      dict set wiz ${dir}_lanes $lanes
      dict set wiz ${dir}_slots $slots
      dict set wiz ${dir}_group $group
      dict set wiz ${dir}_master $master
    }
    lappend result $wiz
  }
  return $result
}

# Builds the GT settings dict of one Wizard line rate.
# Parameter description:
#   jesd_mode : 64B66B or 8B10B
#   rx_rate : RX line rate in GHz
#   tx_rate : TX line rate in GHz
#   ref_clock : Reference clock frequency in MHz
#   transceiver : GTY, GTYP or GTM
# Returns: Dict of the RX_*/TX_* settings of an INTF<i>_GT_SETTINGS(LR<n>_SETTINGS) entry.
proc versal_xcvr_gt_settings {jesd_mode rx_rate tx_rate ref_clock transceiver} {
  set is_64b66b                [expr {$jesd_mode == "64B66B"}]
  set is_gtm                   [expr {$transceiver == "GTM"}]
  set clk_divider              [expr {$is_64b66b ? 66 : 40}]
  set datapath_width           [expr {$is_64b66b ? 64 : 32}]
  set internal_datapath_width  [expr {$is_64b66b ? 64 : 40}]
  set data_encoding            [expr {$is_64b66b ? "64B66B_ASYNC" : "8B10B"}]
  # GTM has no 64B/66B or 8B/10B PCS, the GT adapters do it in fabric
  if {$is_gtm} {
    set clk_divider            [expr {$is_64b66b ? 64 : 40}]
    set datapath_width         $internal_datapath_width
    set data_encoding          RAW
  }
  set rx_progdiv_clock         [format %.3f [expr {$rx_rate * 1000.0 / $clk_divider}]]
  set tx_progdiv_clock         [format %.3f [expr {$tx_rate * 1000.0 / $clk_divider}]]

  set xcvr_param [dict create]

  dict set xcvr_param RX_LINE_RATE ${rx_rate}
  dict set xcvr_param RX_DATA_DECODING ${data_encoding}
  dict set xcvr_param RX_USER_DATA_WIDTH ${datapath_width}
  dict set xcvr_param RX_REFCLK_FREQUENCY ${ref_clock}
  if {!$is_gtm} {
    dict set xcvr_param RX_INT_DATA_WIDTH ${internal_datapath_width}
  }
  dict set xcvr_param RX_OUTCLK_SOURCE {RXPROGDIVCLK}
  dict set xcvr_param RXRECCLK_FREQ_VAL ${rx_progdiv_clock}
  dict set xcvr_param RXPROGDIV_FREQ_VAL ${rx_progdiv_clock}
  dict set xcvr_param RX_PLL_TYPE {LCPLL}
  if {!$is_64b66b} {
    dict set xcvr_param RX_COMMA_P_ENABLE false
    dict set xcvr_param RX_COMMA_M_ENABLE false
    dict set xcvr_param RX_COMMA_SHOW_REALIGN_ENABLE {false}
    dict set xcvr_param RX_SLIDE_MODE {PCS}
  }

  dict set xcvr_param TX_LINE_RATE ${tx_rate}
  dict set xcvr_param TX_DATA_ENCODING ${data_encoding}
  dict set xcvr_param TX_USER_DATA_WIDTH ${datapath_width}
  dict set xcvr_param TX_REFCLK_FREQUENCY ${ref_clock}
  if {!$is_gtm} {
    dict set xcvr_param TX_INT_DATA_WIDTH ${internal_datapath_width}
  }
  dict set xcvr_param TX_OUTCLK_SOURCE {TXPROGDIVCLK}
  dict set xcvr_param TXPROGDIV_FREQ_VAL ${tx_progdiv_clock}
  dict set xcvr_param TX_PLL_TYPE {LCPLL}

  return $xcvr_param
}

# Builds the gtwiz_versal CONFIG dict of one Wizard.
# Parameter description:
#   wiz : Wizard dict from versal_xcvr_partition
#   jesd_mode : 64B66B or 8B10B
#   rx_rates : List of RX line rates in GHz (first entry is the default)
#   tx_rates : List of TX line rates in GHz (empty: the RX default is used)
#   ref_clock : Reference clock frequency in MHz
#   transceiver : GTY, GTYP or GTM
# Returns: Dict of CONFIG.* properties for set_property -dict.
proc versal_xcvr_wizard_config {wiz jesd_mode rx_rates tx_rates ref_clock transceiver} {
  set lanes_per_quad 4

  if {$jesd_mode ni {64B66B 8B10B}} {
    error "Invalid jesd_mode '$jesd_mode'. Must be 64B66B or 8B10B."
  }
  if {$transceiver ni {GTY GTYP GTM}} {
    error "Invalid transceiver '$transceiver'. Must be GTY, GTYP or GTM."
  }

  set rx_no_lanes 0
  foreach n [dict get $wiz rx_lanes] {incr rx_no_lanes $n}
  set tx_no_lanes 0
  foreach n [dict get $wiz tx_lanes] {incr tx_no_lanes $n}
  if {$rx_no_lanes > 0 && $tx_no_lanes > 0} {
    set direction RXTX
  } elseif {$rx_no_lanes > 0} {
    set direction RX
  } elseif {$tx_no_lanes > 0} {
    set direction TX
  } else {
    error "Wizard without lanes."
  }
  if {[llength $rx_rates] == 0} {
    set rx_rates $tx_rates
  }
  if {[llength $tx_rates] == 0} {
    set tx_rates $rx_rates
  }

  set preset ${transceiver}-JESD204_${jesd_mode}
  if {$transceiver == "GTM"} {
    set preset GTM-NRZ_JESD
  }
  if {$direction == "RXTX"} {
    set no_lanes [expr {max($rx_no_lanes, $tx_no_lanes)}]
  } elseif {$direction == "RX"} {
    set no_lanes $rx_no_lanes
  } else {
    set no_lanes $tx_no_lanes
  }
  set num_quads [expr {int(ceil(1.0 * $no_lanes / $lanes_per_quad))}]

  set xcvr_param [versal_xcvr_gt_settings $jesd_mode [lindex $rx_rates 0] [lindex $tx_rates 0] $ref_clock $transceiver]

  set phy_params [dict create]
  dict set phy_params CONFIG.ENABLE_REG_INTERFACE {true}
  dict set phy_params CONFIG.REG_CONF_INTF {AXI_LITE}
  dict set phy_params CONFIG.GT_TYPE ${transceiver}
  dict set phy_params CONFIG.NO_OF_QUADS ${num_quads}
  dict set phy_params CONFIG.NO_OF_INTERFACE {1}
  dict set phy_params CONFIG.LOCATE_BUFG {EXAMPLE_DESIGN}
  dict set phy_params CONFIG.INTF0_PRESET ${preset}
  dict set phy_params CONFIG.INTF0_GT_SETTINGS(LR0_SETTINGS) ${xcvr_param}
  if {$direction != "RXTX"} {
    dict set phy_params CONFIG.INTF0_GT_DIRECTION SIMPLEX_${direction}
    dict set phy_params CONFIG.INTF0_NO_OF_LANES ${no_lanes}
  } else {
    dict set phy_params CONFIG.NO_OF_INTERFACE {2}
    dict set phy_params CONFIG.INTF0_GT_DIRECTION {SIMPLEX_RX}
    dict set phy_params CONFIG.INTF1_GT_DIRECTION {SIMPLEX_TX}
    dict set phy_params CONFIG.INTF0_NO_OF_LANES $rx_no_lanes
    dict set phy_params CONFIG.INTF1_NO_OF_LANES $tx_no_lanes
    dict set phy_params CONFIG.INTF1_PRESET ${preset}
    dict set phy_params CONFIG.INTF1_GT_SETTINGS(LR0_SETTINGS) ${xcvr_param}
  }

  set num_rates [expr {max([llength $rx_rates], [llength $tx_rates])}]
  for {set n 1} {$n < $num_rates} {incr n} {
    set rx_rate [expr {$n < [llength $rx_rates] ? [lindex $rx_rates $n] : [lindex $rx_rates 0]}]
    set tx_rate [expr {$n < [llength $tx_rates] ? [lindex $tx_rates $n] : [lindex $tx_rates 0]}]
    set lr_param [versal_xcvr_gt_settings $jesd_mode $rx_rate $tx_rate $ref_clock $transceiver]
    dict set phy_params CONFIG.INTF0_GT_SETTINGS(LR${n}_SETTINGS) $lr_param
    if {$direction == "RXTX"} {
      dict set phy_params CONFIG.INTF1_GT_SETTINGS(LR${n}_SETTINGS) $lr_param
    }
  }

  if {$direction != "RXTX"} {
    dict set phy_params "CONFIG.QUAD0_${direction}0_OUTCLK_EN" {true}
    dict set phy_params "CONFIG.QUAD0_PROT0_${direction}MSTCLK" ${direction}0
    for {set i 0} {$i < [expr {$lanes_per_quad * $num_quads}]} {incr i} {
      set quad_idx [expr {$i / $lanes_per_quad}]
      set lane_idx [expr {$i % $lanes_per_quad}]
      dict set phy_params "CONFIG.QUAD${quad_idx}_PROT0_${direction}${lane_idx}_EN" [expr {$i < $no_lanes}]
    }
    for {set i 0} {$i < $num_quads} {incr i} {
      dict set phy_params "CONFIG.QUAD${i}_PROT0_LANES" [expr {min($lanes_per_quad, max(0, $no_lanes - $lanes_per_quad * $i))}]
    }
  } else {
    dict set phy_params "CONFIG.QUAD0_RX0_OUTCLK_EN" {true}
    dict set phy_params "CONFIG.QUAD0_TX0_OUTCLK_EN" {true}
    dict set phy_params "CONFIG.QUAD0_PROT0_RXMSTCLK" {RX0}
    for {set i 0} {$i < $num_quads} {incr i} {
      set lanes [expr {min($lanes_per_quad, max(0, $rx_no_lanes - $lanes_per_quad * $i))}]
      if {$lanes != 0} {
        dict set phy_params "CONFIG.QUAD${i}_PROT0_LANES" ${lanes}
        dict set phy_params "CONFIG.QUAD${i}_NO_PROT" {1}
      }
    }
    for {set i 0} {$i < [expr {$lanes_per_quad * $num_quads}]} {incr i} {
      set quad_idx [expr {$i / $lanes_per_quad}]
      set lane_idx [expr {$i % $lanes_per_quad}]
      dict set phy_params "CONFIG.QUAD${quad_idx}_PROT0_RX${lane_idx}_EN" [expr {$i < $rx_no_lanes}]
    }

    dict set phy_params "CONFIG.QUAD0_PROT1_TXMSTCLK" {TX0}
    for {set i 0} {$i < $num_quads} {incr i} {
      set lanes [expr {min($lanes_per_quad, max(0, $tx_no_lanes - $lanes_per_quad * $i))}]
      if {$lanes != 0} {
        if {[dict exists $phy_params "CONFIG.QUAD${i}_PROT0_LANES"]} {
          dict set phy_params "CONFIG.QUAD${i}_NO_PROT" {2}
          dict set phy_params "CONFIG.QUAD${i}_PROT1_LANES" ${lanes}
        } else {
          dict set phy_params "CONFIG.QUAD${i}_NO_PROT" {1}
          dict set phy_params "CONFIG.QUAD${i}_PROT0" {INTF1}
          dict set phy_params "CONFIG.QUAD${i}_PROT0_LANES" ${lanes}
        }
      }
    }
    for {set i 0} {$i < [expr {$lanes_per_quad * $num_quads}]} {incr i} {
      set quad_idx [expr {$i / $lanes_per_quad}]
      set lane_idx [expr {$i % $lanes_per_quad}]
      if {[dict exists $phy_params "CONFIG.QUAD${quad_idx}_NO_PROT"]} {
        set prot_idx [expr {[dict get $phy_params "CONFIG.QUAD${quad_idx}_NO_PROT"] - 1}]
        dict set phy_params "CONFIG.QUAD${quad_idx}_PROT${prot_idx}_TX${lane_idx}_EN" [expr {$i < $tx_no_lanes}]
      }
    }
  }

  for {set i 0} {$i < $num_quads} {incr i} {
    set lanes_in_quad [expr {min($lanes_per_quad, max(0, $no_lanes - $lanes_per_quad * $i))}]
    # HSCLK1 is needed only if lanes 2-3 are used in this quad
    set needs_hsclk1 [expr {$lanes_in_quad > 2}]

    for {set j 0} {$j < $lanes_in_quad} {incr j} {
      dict set phy_params "CONFIG.QUAD${i}_CH${j}_ILORESET_EN" {true}
    }
    dict set phy_params "CONFIG.QUAD${i}_HSCLK0_LCPLLRESET_EN" {true}
    dict set phy_params "CONFIG.QUAD${i}_HSCLK1_LCPLLRESET_EN" $needs_hsclk1
    dict set phy_params "CONFIG.QUAD${i}_HSCLK0_LCPLL_LOCK_EN" {true}
    dict set phy_params "CONFIG.QUAD${i}_HSCLK1_LCPLL_LOCK_EN" $needs_hsclk1
  }

  # A non-master Wizard must not drive the link clocks
  foreach {dir idx} {RX 0 TX 1} {
    if {[set [string tolower $dir]_no_lanes] == 0 || [dict get $wiz [string tolower $dir]_master]} {
      continue
    }
    if {$direction == "RXTX"} {
      dict set phy_params "CONFIG.QUAD0_PROT${idx}_${dir}MSTCLK" {None}
    } else {
      dict set phy_params "CONFIG.QUAD0_PROT0_${dir}MSTCLK" {None}
    }
    dict set phy_params "CONFIG.QUAD0_${dir}0_OUTCLK_EN" {false}
  }

  # In a block design the Wizard always has these ports, as a project IP only
  # when listed; listing them changes no GT attribute.
  if {$transceiver != "GTM"} {
    if {$rx_no_lanes > 0} {
      set ports {}
      if {$jesd_mode == "8B10B"} {
        lappend ports ch_rxslide true
      }
      lappend ports ch_rxlpmen true ch_rxprbssel true ch_rxprbscntreset true \
        ch_rxprbserr true ch_rxprbslocked true ch_rxpolarity true \
        ch_eyescanreset true ch_rxbufstatus true
      dict set phy_params CONFIG.INTF0_OPTIONAL_PORTS $ports
    }
    if {$tx_no_lanes > 0} {
      set intf [expr {$rx_no_lanes > 0 ? 1 : 0}]
      dict set phy_params CONFIG.INTF${intf}_OPTIONAL_PORTS \
        {ch_txprbssel true ch_txpolarity true ch_txbufstatus true}
    }
  }

  return $phy_params
}

# Parses the port declarations of an IP's synth/<module>.v. Only handles one
# "input|output wire [H : L] NAME;" per line.
# Parameter description:
#   verilog_file : Path of the Verilog file
# Returns: List of {dir width name} in file order (width 1 when there is no range).
proc versal_xcvr_ip_ports {verilog_file} {
  set fh [open $verilog_file]
  set ports {}
  while {[gets $fh line] >= 0} {
    if {[regexp {^\s*(input|output|inout)\s+(?:wire\s+)?(?:\[\s*(\d+)\s*:\s*(\d+)\s*\]\s*)?(\w+)\s*;} \
          $line -> dir msb lsb name]} {
      set width [expr {$msb eq "" ? 1 : abs($msb - $lsb) + 1}]
      lappend ports [list $dir $width $name]
    }
  }
  close $fh
  return $ports
}

# Returns the BUFG_GT SIM_DEVICE value for a Versal part.
# Parameter description:
#   part : Part name
proc versal_xcvr_sim_device {part} {
  set p [get_parts -quiet $part]
  if {[llength $p] != 1 || [get_property ARCHITECTURE $p] ne "versal"} {
    error "versal_xcvr_sim_device: $part is not a Versal part."
  }
  set family [get_property FAMILY $p]
  # The bufg_gt IP reads SIM_DEVICE from the device data, which is not
  # exposed to Tcl; this table matches what it emits in Vivado 2026.1.
  switch -- [regsub {^(q|qr|a)(?=versal)} $family {}] {
    versalaicore {return VERSAL_AI_CORE}
    versalaiedge {return VERSAL_AI_EDGE}
    versalaiedge2 {return VERSAL_AI_EDGE_2}
    versalprime {return VERSAL_PRIME}
    versalprime2 {return VERSAL_PRIME_2}
    versalpremium {return VERSAL_PREMIUM}
    versalhbm {return VERSAL_HBM}
    versalrf {return VERSAL_RF}
    default {error "versal_xcvr_sim_device: unknown Versal family '$family' of $part."}
  }
}

# Verilog part select of a packed gt_* port, or the whole port.
proc versal_xcvr_slice {port total lo width} {
  if {$width == $total} {
    return $port
  }
  if {$width == 1} {
    return "${port}\[$lo\]"
  }
  return "${port}\[[expr {$lo + $width - 1}]:$lo\]"
}

# Unit of a util_adxcvr gt_* port: rx_lane, tx_lane, rx_link, tx_link, wizard,
# lcpll, quad or port.
proc versal_xcvr_port_kind {name} {
  if {[regexp {^gt_(rx|tx)_(outclk|clr)$} $name -> d]} {
    return ${d}_link
  }
  if {[regexp {^gt_((rx|tx)_rst_done|powergood|iloreset)$} $name]} {
    return wizard
  }
  if {$name eq "gt_lcpll_lock"} {
    return lcpll
  }
  if {[regexp {^gt_(rx|tx)_} $name -> d]} {
    return ${d}_lane
  }
  if {$name in {gt_freerun_clk gt_axi_resetn}} {
    return port
  }
  return quad
}

# Number of units of a util_adxcvr gt_* port.
# Parameter description:
#   name : Port name
#   counts : Dict with keys rx_lanes, tx_lanes, quads, wizards, rx_links, tx_links
proc versal_xcvr_port_units {name counts} {
  set kind [versal_xcvr_port_kind $name]
  switch -- $kind {
    lcpll {return [expr {2 * [dict get $counts quads]}]}
    port {return 1}
    default {return [dict get $counts ${kind}s]}
  }
}

# Mapping rule of one Wizard port.
# Parameter description:
#   ctx : Wizard context built by versal_xcvr_wrapper
#   name : Wizard port name
# Returns: {} when no rule applies, else {dir kind args...} with dir the
#   direction the Wizard port must have and kind one of:
#   port <gt_port> <unit> : connected to that unit (lane, quad, LCPLL,
#     Wizard or link) of a util_adxcvr gt_* port
#   zero : input tied to 0
#   open : output left unconnected
proc versal_xcvr_port_rule {ctx name} {
  set quads [dict get $ctx quads]
  set k [dict get $ctx index]

  set ch_rules {
    rxdata        {output gt_rx_data}
    rxheader      {output gt_rx_header}
    rxheadervalid {output gt_rx_headervalid}
    rxctrl0       {output gt_rx_ctrl0}
    rxctrl1       {output gt_rx_ctrl1}
    rxctrl2       {output gt_rx_ctrl2}
    rxctrl3       {output gt_rx_ctrl3}
    rxgearboxslip {input gt_rx_gearboxslip}
    rxslide       {input gt_rx_slide}
    rxrate        {input gt_rx_rate}
    rxlpmen       {input gt_rx_lpmen}
    rxprbssel     {input gt_rx_prbssel}
    rxprbscntreset {input gt_rx_prbscntreset}
    rxprbserr     {output gt_rx_prbserr}
    rxprbslocked  {output gt_rx_prbslocked}
    rxpolarity    {input gt_rx_polarity}
    eyescanreset  {input gt_rx_eyescanreset}
    rxbufstatus   {output gt_rx_bufstatus}
    txdata        {input gt_tx_data}
    txheader      {input gt_tx_header}
    txctrl0       {input gt_tx_ctrl0}
    txctrl1       {input gt_tx_ctrl1}
    txctrl2       {input gt_tx_ctrl2}
    txrate        {input gt_tx_rate}
    txprbssel     {input gt_tx_prbssel}
    txpolarity    {input gt_tx_polarity}
    txbufstatus   {output gt_tx_bufstatus}
  }
  set axi_outputs {awready wready bresp bvalid arready rdata rresp rvalid}

  if {$name eq "gtwiz_freerun_clk"} {
    return {input port gt_freerun_clk 0}
  }
  if {$name eq "gtpowergood"} {
    return [list output port gt_powergood $k]
  }

  if {[regexp {^QUAD(\d+)_(.+)$} $name -> j rest]} {
    if {$j >= [llength $quads]} {
      return {}
    }
    set q [lindex $quads $j]
    if {$rest eq "GTREFCLK0"} {
      return [list input port gt_refclk $q]
    }
    if {$rest eq "s_axi_lite_resetn"} {
      return {input port gt_axi_resetn 0}
    }
    if {[regexp {^s_axi_lite_(\w+)$} $rest -> sig]} {
      return [list [expr {$sig in $axi_outputs ? "output" : "input"}] port gt_axi_$sig $q]
    }
    if {[regexp {^(rx|tx)(p|n)$} $rest -> d pn]} {
      return [list [expr {$d eq "rx" ? "input" : "output"}] port gt_${d}${pn} $q]
    }
    if {[regexp {^(RX|TX)(\d)_usrclk$} $rest -> d c]} {
      return [list input port gt_[string tolower $d]_usrclk [expr {$q * 4 + $c}]]
    }
    if {[regexp {^(RX|TX)(\d)_outclk$} $rest -> d c]} {
      set d [string tolower $d]
      if {$j == 0 && $c == 0 && [dict get $ctx ${d}_master]} {
        return [list output port gt_${d}_outclk [dict get $ctx ${d}_group]]
      }
      return {output open}
    }
    if {[regexp {^hsclk\d_lcpllreset$} $rest]} {
      return [list input port gt_lcpll_rst $q]
    }
    if {[regexp {^hsclk(\d)_lcplllock$} $rest -> h]} {
      return [list output port gt_lcpll_lock [expr {$q * 2 + $h}]]
    }
    if {[regexp {^ch\d_iloreset$} $rest]} {
      return [list input port gt_iloreset $k]
    }
    return {}
  }

  if {[regexp {^INTF(\d+)_(.+)$} $name -> i rest]} {
    if {$i ni [dict values [dict get $ctx intf]]} {
      return {}
    }
    # Each link resets its own direction through rst_*_pll_and_datapath_in
    if {$rest eq "rst_all_in"} {
      return {input zero}
    }
    if {[regexp -nocase {^(?:rst_(rx|tx)_(pll_and_datapath_in|datapath_in|done_out)|(rx|tx)_(clr_out|clrb_leaf_out)|(rx|tx)(\d+)_ch_(\w+))$} \
          $rest -> d1 rst d2 clr d3 m sig]} {
      set d [string tolower "$d1$d2$d3"]
      if {![dict exists $ctx intf $d] || [dict get $ctx intf $d] != $i} {
        return {}
      }
      # The Wizard holds its PLLs in master reset while pll_and_datapath_in is
      # high and gt_*_rst stays high until the LCPLL locks, so
      # pll_and_datapath_in takes the gt_*_pll_rst pulse instead.
      switch -- "$rst$clr" {
        pll_and_datapath_in {return [list input port gt_${d}_pll_rst [dict get $ctx ${d}_rst_slot]]}
        datapath_in {return [list input port gt_${d}_rst [dict get $ctx ${d}_rst_slot]]}
        done_out {return [list output port gt_${d}_rst_done $k]}
        clr_out {
          if {[dict get $ctx ${d}_master]} {
            return [list output port gt_${d}_clr [dict get $ctx ${d}_group]]
          }
          return {output open}
        }
        clrb_leaf_out {return {output open}}
      }
      if {[string range $sig 0 1] ne $d && !($d eq "rx" && $sig eq "eyescanreset")} {
        return {}
      }
      set slots [dict get $ctx ${d}_slots]
      if {$m >= [llength $slots]} {
        return {}
      }
      if {[dict exists $ch_rules $sig]} {
        lassign [dict get $ch_rules $sig] dir gp
        return [list $dir port $gp [lindex $slots $m]]
      }
      # Not used by the GT adapters; 64B66B_ASYNC does not use txsequence.
      switch -- $sig {
        txsequence {return {input zero}}
        rxdatavalid -
        rxstartofseq -
        rxcommadet -
        rxbyteisaligned -
        rxbyterealign {return {output open}}
      }
    }
    return {}
  }
  return {}
}

# Returns the util_adxcvr parameters that describe the Wizards and links.
# Parameter description:
#   wizards : Wizard dicts from versal_xcvr_partition
#   ip_ports : versal_xcvr_ip_ports result of each Wizard IP, parallel to wizards
#   rx_groups, tx_groups : Slot lists given to versal_xcvr_partition
#   rx_clk_lanes, tx_clk_lanes : Lane of <dir>_out_clk per link, parallel to the groups
# Returns: Dict of CONFIG.* properties for set_property -dict.
proc versal_xcvr_topology {wizards ip_ports rx_groups tx_groups rx_clk_lanes tx_clk_lanes} {
  if {[llength $wizards] > 8 || [llength $ip_ports] != [llength $wizards]} {
    error "versal_xcvr_topology: expected up to 8 Wizards, each with its port list."
  }
  set quad_wizard [lrepeat 8 f]
  set hsclk1 0
  for {set k 0} {$k < [llength $wizards]} {incr k} {
    set names [lmap p [lindex $ip_ports $k] {lindex $p 2}]
    set j 0
    foreach q [dict get [lindex $wizards $k] quads] {
      if {$q > 7} {
        error "versal_xcvr_topology: quad $q is above the last quad (7)."
      }
      lset quad_wizard $q [format %x $k]
      if {"QUAD${j}_hsclk0_lcplllock" ni $names} {
        error "versal_xcvr_topology: Wizard $k has no QUAD${j}_hsclk0_lcplllock."
      }
      if {"QUAD${j}_hsclk1_lcplllock" in $names} {
        set hsclk1 [expr {$hsclk1 | (1 << $q)}]
      }
      incr j
    }
  }
  set cfg [dict create \
    CONFIG.NUM_OF_WIZARDS [llength $wizards] \
    CONFIG.QUAD_WIZARD "32'h[join [lreverse $quad_wizard] {}]" \
    CONFIG.QUAD_HSCLK1 [format "8'h%02x" $hsclk1]]

  foreach d {rx tx} {
    set D [string toupper $d]
    set groups [set ${d}_groups]
    set clk_lanes [set ${d}_clk_lanes]
    if {[llength $groups] > 8 || [llength $clk_lanes] != [llength $groups]} {
      error "versal_xcvr_topology: expected up to 8 $D links, each with its clock lane."
    }
    set lane_link [lrepeat 32 f]
    for {set g 0} {$g < [llength $groups]} {incr g} {
      foreach s [lindex $groups $g] {
        if {![string is integer -strict $s] || $s < 0 || $s > 31} {
          error "versal_xcvr_topology: invalid $D lane '$s'."
        }
        if {[lindex $lane_link $s] ne "f"} {
          error "versal_xcvr_topology: $D lane $s is in two links."
        }
        lset lane_link $s $g
      }
    }
    # util_adxcvr maps the n-th clock lane to link n
    set mask 0
    set prev -1
    foreach lane $clk_lanes {
      if {![string is integer -strict $lane] || $lane <= $prev || $lane > 31} {
        error "versal_xcvr_topology: invalid $D clock lanes '$clk_lanes', expected ascending lanes up to 31."
      }
      set mask [expr {$mask | (1 << $lane)}]
      set prev $lane
    }
    dict set cfg CONFIG.${D}_NUM_OF_LINKS [llength $groups]
    dict set cfg CONFIG.${D}_LANE_LINK "128'h[join [lreverse $lane_link] {}]"
    dict set cfg CONFIG.${D}_CLK_LANES [format "32'h%08x" $mask]
  }
  return $cfg
}

# Generates the Verilog wrapper of the gtwiz_versal IP(s) of one util_adxcvr.
# Parameter description:
#   module : Name of the generated module
#   wizards : Wizard dicts from versal_xcvr_partition
#   ip_modules : IP module names, parallel to wizards
#   ip_ports : versal_xcvr_ip_ports result of each IP, parallel to wizards
#   rx_groups, tx_groups : Slot lists given to versal_xcvr_partition
#   gt_ports : {name width dir ?scalar?} of every util_adxcvr gt_* port, with
#     dir the wrapper's direction (input or output) and scalar for 1-bit
#     ports that are not vectors
# Returns: The Verilog text.
proc versal_xcvr_wrapper {module wizards ip_modules ip_ports rx_groups tx_groups gt_ports} {
  if {[llength $ip_modules] != [llength $wizards] || [llength $ip_ports] != [llength $wizards]} {
    error "versal_xcvr_wrapper: wizards, ip_modules and ip_ports must have the same length."
  }

  set pwidth [dict create]
  set pdir [dict create]
  foreach p $gt_ports {
    lassign $p name w dir
    dict set pwidth $name $w
    dict set pdir $name $dir
  }
  foreach p {gt_refclk gt_powergood} {
    if {![dict exists $pwidth $p]} {
      error "versal_xcvr_wrapper: util_adxcvr has no $p port."
    }
  }
  set counts [dict create quads [dict get $pwidth gt_refclk] wizards [llength $wizards]]
  foreach d {rx tx} {
    dict set counts ${d}_lanes [expr {[dict exists $pwidth gt_${d}_rst] ? [dict get $pwidth gt_${d}_rst] : 0}]
    dict set counts ${d}_links [llength [set ${d}_groups]]
  }
  set unit_width [dict create]
  dict for {name w} $pwidth {
    set n [versal_xcvr_port_units $name $counts]
    if {$n == 0 || $w % $n != 0} {
      error "versal_xcvr_wrapper: util_adxcvr $name is $w bits wide, which does not fit $n units."
    }
    dict set unit_width $name [expr {$w / $n}]
  }

  set required [dict create]
  set driven [dict create]
  set lane_outputs [dict create rx {} tx {}]
  foreach {name dir} $pdir {
    if {$dir eq "output" && [regexp {^(rx|tx)_lane$} [versal_xcvr_port_kind $name] -> d]} {
      dict lappend lane_outputs $d $name
    }
  }
  set quad_outputs {gt_txp gt_txn gt_axi_awready gt_axi_wready gt_axi_bresp gt_axi_bvalid
                    gt_axi_arready gt_axi_rdata gt_axi_rresp gt_axi_rvalid}

  set blocks {}
  for {set k 0} {$k < [llength $wizards]} {incr k} {
    set wiz [lindex $wizards $k]
    set ip [lindex $ip_modules $k]

    set ctx [dict create index $k quads [dict get $wiz quads] intf [dict create]]
    dict lappend required gt_powergood $k
    foreach q [dict get $wiz quads] {
      foreach p $quad_outputs {
        dict lappend required $p $q
      }
      dict lappend required gt_lcpll_lock [expr {$q * 2}]
    }
    foreach d {rx tx} {
      dict set ctx ${d}_slots [dict get $wiz ${d}_slots]
      dict set ctx ${d}_master [dict get $wiz ${d}_master]
      dict set ctx ${d}_group [dict get $wiz ${d}_group]
      if {[llength [dict get $wiz ${d}_slots]] > 0} {
        dict set ctx intf $d [dict size [dict get $ctx intf]]
        dict set ctx ${d}_rst_slot [lindex [set ${d}_groups] [dict get $wiz ${d}_group] 0]
        dict lappend required gt_${d}_rst_done $k
        if {[dict get $wiz ${d}_master]} {
          dict lappend required gt_${d}_outclk [dict get $wiz ${d}_group]
          dict lappend required gt_${d}_clr [dict get $wiz ${d}_group]
        }
        foreach s [dict get $wiz ${d}_slots] {
          foreach p [dict get $lane_outputs $d] {
            dict lappend required $p $s
          }
        }
      }
    }

    set conns {}
    foreach p [lindex $ip_ports $k] {
      lassign $p dir width name
      set rule [versal_xcvr_port_rule $ctx $name]
      if {$rule eq {} || [lindex $rule 0] ne $dir} {
        if {$dir ne "output"} {
          error "versal_xcvr_wrapper: no mapping for $ip/$name"
        }
        puts "WARNING: versal_xcvr_wrapper: no mapping for $ip/$name, left unconnected."
        lappend conns $name {}
        continue
      }
      switch -- [lindex $rule 1] {
        port {
          lassign [lrange $rule 2 end] gp unit
          if {![dict exists $pwidth $gp] || [dict get $pdir $gp] ne $dir} {
            error "versal_xcvr_wrapper: util_adxcvr has no gt_* port for $ip/$name ($gp, wrapper $dir)."
          }
          set uw [dict get $unit_width $gp]
          if {$width != $uw} {
            error "versal_xcvr_wrapper: $ip/$name is $width bits wide, $gp has $uw bits per unit."
          }
          if {$unit >= [versal_xcvr_port_units $gp $counts]} {
            error "versal_xcvr_wrapper: $ip/$name maps to unit $unit of $gp, which has [versal_xcvr_port_units $gp $counts]."
          }
          if {$dir eq "output"} {
            if {[dict exists $driven $gp] && $unit in [dict get $driven $gp]} {
              error "versal_xcvr_wrapper: unit $unit of $gp has more than one driver."
            }
            dict lappend driven $gp $unit
          }
          lappend conns $name [versal_xcvr_slice $gp [dict get $pwidth $gp] [expr {$unit * $uw}] $uw]
        }
        zero {
          lappend conns $name [expr {$width == 1 ? "1'b0" : "${width}'d0"}]
        }
        open {
          lappend conns $name {}
        }
      }
    }

    set l {}
    foreach {name conn} $conns {
      lappend l "    .$name ($conn)"
    }
    lappend blocks "  $ip i_wiz_$k (\n[join $l ",\n"]);"
  }

  set decls {}
  set ties {}
  foreach p [lsort -index 0 $gt_ports] {
    lassign $p name w dir scalar
    # As a module reference, IPI would infer AXI and clock interfaces on these
    # ports and warn that the pin-level nets override them
    lappend decls [format "  (* X_INTERFACE_IGNORE = \"true\" *) %-6s %-10s %s" \
      $dir [expr {$scalar eq "scalar" ? "" : "\[[expr {$w - 1}]:0\]"}] $name]
    if {$dir ne "output"} {
      continue
    }
    set units [versal_xcvr_port_units $name $counts]
    set uw [dict get $unit_width $name]
    set have [expr {[dict exists $driven $name] ? [dict get $driven $name] : {}}]
    if {[dict exists $required $name]} {
      foreach u [dict get $required $name] {
        if {$u ni $have} {
          error "versal_xcvr_wrapper: no Wizard drives unit $u of $name."
        }
      }
    }
    set lo -1
    for {set u 0} {$u <= $units} {incr u} {
      if {$u < $units && $u ni $have} {
        if {$lo < 0} {
          set lo $u
        }
        continue
      }
      if {$lo >= 0} {
        set gap [expr {($u - $lo) * $uw}]
        set lhs [versal_xcvr_slice $name $w [expr {$lo * $uw}] $gap]
        lappend ties $lhs [expr {$gap == 1 ? "1'b0" : "${gap}'d0"}]
        set lo -1
      }
    }
  }

  set t "// Generated by adi_xcvr_versal.tcl, do not edit.\n\n"
  append t "`timescale 1ns/100ps\n\n"
  append t "module $module (\n[join $decls ",\n"]);\n\n"
  foreach {lhs rhs} $ties {
    append t "  assign $lhs = $rhs;\n"
  }
  if {[llength $ties] > 0} {
    append t "\n"
  }
  append t "[join $blocks "\n\n"]\n\nendmodule\n"
  return $t
}

# Line rates of one direction of a util_adxcvr cell, in GHz.
proc ad_xcvr_versal_rates {cell dir} {
  set rates [string map {, " "} [get_property CONFIG.${dir}_LANE_RATES $cell]]
  if {[llength $rates] == 0} {
    set rates [list [get_property CONFIG.${dir}_LANE_RATE $cell]]
  }
  return $rates
}

# LANE_SLOTS value for axi_adxcvr: logical lane i's slot in bits [8i+7:8i].
proc versal_xcvr_lane_slots_hex {slots} {
  set hex ""
  for {set i 31} {$i >= 0} {incr i -1} {
    append hex [format %02x [expr {$i < [llength $slots] ? [lindex $slots $i] : 0}]]
  }
  return "256'h$hex"
}

# Called by ad_xcvrcon for each link of a Versal util_adxcvr.
# Parameter description:
#   u_xcvr, a_xcvr : util_adxcvr and axi_adxcvr cell names
#   tx_or_rx_n, qpll_enable : the axi_adxcvr parameters
#   slots : Slot of each lane of the link (slot = quad * 4 + channel)
#   index : First util_adxcvr lane of the link; its <dir>_out_clk is the link clock
proc ad_xcvr_versal_prepare {u_xcvr a_xcvr tx_or_rx_n qpll_enable slots index} {
  global xcvr_versal_qpll_owner
  global xcvr_versal_groups
  global xcvr_versal_clk_lanes
  global xcvr_versal_axi_xcvrs

  if {[llength $slots] == 0} {
    error "ERROR: ad_xcvr_versal_prepare: $a_xcvr has no lanes"
  }
  # axi_adxcvr numbers its quads from the quad of the link's first lane
  set base [expr {$index / 4 * 4}]
  set rel {}
  foreach s $slots {
    if {$s < $base} {
      error "ERROR: ad_xcvr_versal_prepare: $a_xcvr: slot $s is below quad [expr {$base / 4}], the first quad of this link"
    }
    lappend rel [expr {$s - $base}]
  }

  set cell [get_bd_cells $u_xcvr]
  set dir [expr {$tx_or_rx_n ? "TX" : "RX"}]
  set rates [ad_xcvr_versal_rates $cell $dir]
  if {[llength $rates] > 8} {
    error "ERROR: $u_xcvr: at most 8 lane rates are supported"
  }
  set hex ""
  for {set n 7} {$n >= 0} {incr n -1} {
    set khz [expr {$n < [llength $rates] ? int(round([lindex $rates $n] * 1000000.0)) : 0}]
    append hex [format %08x $khz]
  }
  ad_ip_parameter $a_xcvr CONFIG.XCVR_TYPE [get_property CONFIG.XCVR_TYPE $cell]
  ad_ip_parameter $a_xcvr CONFIG.NUM_RATES [llength $rates]
  ad_ip_parameter $a_xcvr CONFIG.LANE_RATES_KHZ "256'h$hex"
  ad_ip_parameter $a_xcvr CONFIG.REF_CLK_KHZ [expr {int(round([get_property CONFIG.REF_CLK_RATE $cell] * 1000))}]
  ad_ip_parameter $u_xcvr CONFIG.${dir}_NUM_RATES [llength $rates]

  if {$qpll_enable == 1} {
    set xcvr_versal_qpll_owner($u_xcvr) 1
  }
  ad_ip_parameter $u_xcvr CONFIG.PLL_RST_SEL [expr {[info exists xcvr_versal_qpll_owner($u_xcvr)] ? 0 : 1}]
  ad_ip_parameter $a_xcvr CONFIG.NUM_OF_QUADS [expr {[::tcl::mathfunc::max {*}$rel] / 4 + 1}]
  ad_ip_parameter $a_xcvr CONFIG.LANE_SLOTS [versal_xcvr_lane_slots_hex $rel]

  set d [string tolower $dir]
  lappend xcvr_versal_groups($u_xcvr,$d) $slots
  lappend xcvr_versal_clk_lanes($u_xcvr,$d) $index
  lappend xcvr_versal_axi_xcvrs($u_xcvr) $a_xcvr
}

# Builds the Wizard IPs of every Versal util_adxcvr ad_xcvrcon connected.
# Called once after system_bd.tcl.
proc ad_xcvr_versal_finalize {} {
  global xcvr_versal_groups
  global xcvr_versal_clk_lanes
  global xcvr_versal_qpll_owner
  global xcvr_versal_axi_xcvrs

  set utils {}
  foreach k [array names xcvr_versal_groups] {
    set u [lindex [split $k ,] 0]
    if {$u ni $utils} {
      lappend utils $u
    }
  }
  foreach u $utils {
    if {[string first / $u] >= 0} {
      error "ERROR: ad_xcvr_versal_finalize: util_adxcvr cell $u must be at the top level of the block design, not in a hierarchy"
    }
  }
  foreach u [lsort $utils] {
    set cell [get_bd_cells $u]
    if {![info exists xcvr_versal_qpll_owner($u)] && ![info exists xcvr_versal_groups($u,tx)] &&
        [info exists xcvr_versal_axi_xcvrs($u)] && [llength $xcvr_versal_axi_xcvrs($u)] == 1} {
      set a [lindex $xcvr_versal_axi_xcvrs($u) 0]
      ad_ip_parameter $a CONFIG.QPLL_ENABLE 1
      ad_ip_parameter $u CONFIG.PLL_RST_SEL 0
      set net [get_bd_nets -quiet -of_objects [get_bd_pins $a/up_pll_rst]]
      if {$net ne ""} {
        set cpll_rst [lsearch -all -inline [get_bd_pins -of_objects $net] /$u/up_cpll_rst_*]
        if {$cpll_rst ne ""} {
          disconnect_bd_net $net [get_bd_pins $cpll_rst]
          ad_xcvrpll $a/up_pll_rst $u/up_qpll_rst_*
        }
      }
    }
    set transceiver [versal_xcvr_gt_type [get_property CONFIG.XCVR_TYPE $cell]]
    if {$transceiver eq "GTM"} {
      foreach p {RX_LANE_INVERT TX_LANE_INVERT} {
        if {[get_property CONFIG.$p $cell] != 0} {
          error "ERROR: ad_xcvr_versal_finalize: $u: $p is not supported on GTM (XCVR_TYPE 13); the GTM Wizard has no polarity ports"
        }
      }
    } elseif {[info exists xcvr_versal_axi_xcvrs($u)]} {
      foreach a $xcvr_versal_axi_xcvrs($u) {
        # The Wizard builds the GT for DFE (RX_EQ_MODE); software may select LPM
        if {[get_property CONFIG.TX_OR_RX_N [get_bd_cells $a]] == 0} {
          ad_ip_parameter $a CONFIG.LPM_OR_DFE_N 0
        }
      }
    }
    set ref_clock [get_property CONFIG.REF_CLK_RATE $cell]
    if {$ref_clock <= 0} {
      error "ERROR: ad_xcvr_versal_finalize: REF_CLK_RATE of $u is not set"
    }
    set jesd_mode [expr {[get_property CONFIG.LINK_MODE $cell] == 2 ? "64B66B" : "8B10B"}]
    foreach d {rx tx} {
      set ${d}_groups {}
      set ${d}_clk_lanes {}
      set ${d}_rates {}
      if {[info exists xcvr_versal_groups($u,$d)]} {
        set ${d}_groups $xcvr_versal_groups($u,$d)
        set ${d}_clk_lanes $xcvr_versal_clk_lanes($u,$d)
        set ${d}_rates [ad_xcvr_versal_rates $cell [string toupper $d]]
      }
      if {[llength [set ${d}_rates]] > 1} {
        error "ERROR: ad_xcvr_versal_finalize: $u: multiple lane rates are not supported yet on Versal (the Wizard emits RXOUTCLK_FREQ = inf)"
      }
    }
    # GTM 64B/66B has no lane rate / 66 GT clock: the link clock is the
    # reference clock, brought in on gtm_link_clk
    set gtm_64b66b [expr {$transceiver eq "GTM" && $jesd_mode eq "64B66B"}]
    if {$gtm_64b66b} {
      foreach d {rx tx} {
        foreach rate [set ${d}_rates] {
          set link_clock [expr {$rate * 1000.0 / 66}]
          if {abs($ref_clock - $link_clock) > 0.001} {
            error "ERROR: ad_xcvr_versal_finalize: $u: GTM 64B66B needs REF_CLK_RATE = [string toupper $d] lane rate / 66 = [format %.3f $link_clock] MHz, not $ref_clock MHz (the reference clock is the link clock)"
          }
        }
      }
      set p [get_bd_pins -quiet $u/gtm_link_clk]
      if {$p eq "" || [get_bd_nets -quiet -of_objects $p] eq ""} {
        error "ERROR: ad_xcvr_versal_finalize: $u/gtm_link_clk is not connected; GTM 64B66B needs the reference clock (lane rate / 66) there, from its buffer's ODIV2 through a BUFG_GT"
      }
    }
    set wizards [versal_xcvr_partition $rx_groups $tx_groups [get_property CONFIG.NON_CONSECUTIVE_QUADS $cell]]

    set wiz_quads {}
    foreach w $wizards {
      set wiz_quads [concat $wiz_quads [dict get $w quads]]
    }
    foreach p [get_bd_pins -quiet $u/*] {
      set name [get_property NAME $p]
      if {[regexp {^(rx|tx)_(\d+)_[pn]$} $name -> d lane] &&
          [expr {$lane / 4}] ni $wiz_quads &&
          [get_bd_nets -quiet -of_objects $p] ne ""} {
        error "ERROR: ad_xcvr_versal_finalize: $u/$name is connected, but quad [expr {$lane / 4}] (lane $lane) gets no Wizard because no JESD link uses it; reduce the number of lanes of $u or the link lane count"
      }
    }

    set modules {}
    set ports {}
    for {set k 0} {$k < [llength $wizards]} {incr k} {
      set m ${u}_gt$k
      create_ip -name gtwiz_versal -vendor xilinx.com -library ip -module_name $m
      set_property -dict [versal_xcvr_wizard_config [lindex $wizards $k] $jesd_mode \
        $rx_rates $tx_rates $ref_clock $transceiver] [get_ips $m]
      generate_target all [get_ips $m]
      set synth [lsearch -inline -glob \
        [get_files -all -of_objects [get_files [get_property IP_FILE [get_ips $m]]]] */synth/$m.v]
      if {$synth eq ""} {
        error "ERROR: ad_xcvr_versal_finalize: synth/$m.v of $m was not generated"
      }
      lappend modules $m
      lappend ports [versal_xcvr_ip_ports $synth]
    }

    set_property -dict [concat \
      [versal_xcvr_topology $wizards $ports $rx_groups $tx_groups $rx_clk_lanes $tx_clk_lanes] \
      [list CONFIG.SIM_DEVICE [versal_xcvr_sim_device [get_property PART [current_project]]]]] $cell
    set gt_ports {}
    foreach p [get_bd_pins $u/gt_*] {
      set left [get_property LEFT $p]
      lappend gt_ports [list [get_property NAME $p] \
        [expr {$left eq "" ? 1 : abs($left - [get_property RIGHT $p]) + 1}] \
        [expr {[get_property DIR $p] eq "I" ? "output" : "input"}] \
        [expr {$left eq "" ? "scalar" : ""}]]
    }

    # The module reference needs its source in sources_1. With ADI_PROJECT_DIR
    # the project name carries that directory too, which DIRECTORY already has.
    set dir [file join [get_property DIRECTORY [current_project]] \
      [file tail [current_project]].gen versal_xcvr]
    file mkdir $dir
    set wrap [file join $dir ${u}_gt_wrap.v]
    set fh [open $wrap w]
    puts -nonewline $fh [versal_xcvr_wrapper ${u}_gt_wrap $wizards $modules $ports \
      $rx_groups $tx_groups $gt_ports]
    close $fh
    add_files -norecurse -fileset sources_1 $wrap
    update_compile_order -fileset sources_1

    create_bd_cell -type module -reference ${u}_gt_wrap ${u}_gt
    foreach p [get_bd_pins $u/gt_*] {
      connect_bd_net $p [get_bd_pins ${u}_gt/[get_property NAME $p]]
    }
    # Hierarchy pins are not named like the core's: address <u>/core/<pin>
    set_property NAME ${u}_core $cell
    group_bd_cells $u [get_bd_cells [list ${u}_core ${u}_gt]]
    set_property NAME core [get_bd_cells $u/${u}_core]
    set_property NAME gt [get_bd_cells $u/${u}_gt]
  }
  array unset xcvr_versal_groups
  array unset xcvr_versal_clk_lanes
  array unset xcvr_versal_qpll_owner
  array unset xcvr_versal_axi_xcvrs
}
