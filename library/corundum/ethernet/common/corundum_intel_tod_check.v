// ***************************************************************************
// ***************************************************************************
// Copyright (C) 2026 Analog Devices, Inc. All rights reserved.
//
// In this HDL repository, there are many different and unique modules, consisting
// of various HDL (Verilog or VHDL) components. The individual modules are
// developed independently, and may be accompanied by separate and unique license
// terms.
//
// The user should read each of these license terms, and understand the
// freedoms and responsibilities that he or she has by using this source/core.
//
// This core is distributed in the hope that it will be useful, but WITHOUT ANY
// WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR
// A PARTICULAR PURPOSE.
//
// Redistribution and use of source or resulting binaries, with or without modification
// of this file, are permitted under one of the following two license terms:
//
//   1. The GNU General Public License version 2 as published by the
//      Free Software Foundation, which can be found in the top level directory
//      of this repository (LICENSE_GPL2), and also online at:
//      <https://www.gnu.org/licenses/old-licenses/gpl-2.0.html>
//
// OR
//
//   2. An ADI specific BSD license, which can be found in the top level directory
//      of this repository (LICENSE_ADIBSD), and also on-line at:
//      https://github.com/analogdevicesinc/hdl/blob/main/LICENSE_ADIBSD
//      This will allow to generate bit files and not release the source code,
//      as long as it attaches to an ADI device.
//
// ***************************************************************************
// ***************************************************************************

/*
 * Flags a ToD discontinuity, for eth_f's ToD valid (UG 683023 7.14.1).
 * Corundum's ts_step cannot be used: it also pulses for every tracking
 * correction. step rises when the per-cycle increment changes by more than
 * THRESH_FNS (above the leaf's few-ns phase corrections) or the seconds field
 * neither holds nor advances by one.
 */

`timescale 1ns/100ps

module corundum_intel_tod_check #(
  // 16 ns in 1/65536 ns
  parameter THRESH_FNS = 16 * 65536
) (
  input          clk,
  input          rst,
  input  [95:0]  tod,
  output         step
);

  // ToD as {48-bit seconds, 32-bit ns, 16-bit fractional ns}
  localparam [48:0] NS_PER_S_FNS = 49'd1000000000 << 16;

  reg [95:0] tod_d = 96'd0;
  reg        sec_same = 1'b0;
  reg        sec_next = 1'b0;
  reg [48:0] inc_raw = 49'd0;
  reg [48:0] inc = 49'd0;
  reg [48:0] inc_d = 49'd0;
  reg        sec_bad = 1'b0;
  // the four pipeline registers hold real increments only after a few cycles
  reg [2:0]  warm = 3'd0;
  reg        step_reg = 1'b0;

  // increments are signed: a backward jump makes one negative
  wire signed [49:0] inc_diff = $signed({inc[48], inc}) - $signed({inc_d[48], inc_d});

  always @(posedge clk) begin
    tod_d <= tod;
    sec_same <= tod[95:48] == tod_d[95:48];
    sec_next <= tod[95:48] == tod_d[95:48] + 48'd1;
    inc_raw <= {1'b0, tod[47:0]} - {1'b0, tod_d[47:0]};

    inc <= sec_next ? inc_raw + NS_PER_S_FNS : inc_raw;
    sec_bad <= !sec_same && !sec_next;

    inc_d <= inc;
    step_reg <= &warm && (sec_bad || inc_diff > THRESH_FNS || inc_diff < -THRESH_FNS);
    if (!(&warm))
      warm <= warm + 3'd1;

    if (rst) begin
      warm <= 3'd0;
      step_reg <= 1'b0;
    end
  end

  assign step = step_reg;

endmodule
