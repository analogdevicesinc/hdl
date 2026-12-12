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

`timescale 1ps/1ps

/*
 * Inferred stand-in for the xpm_memory_tdpram of hsci_master_top: true dual
 * port, independent clocks, byte write enables, read latency 2 (RAM output
 * register plus one pipeline register, reset to 0) and "no_change" writes,
 * where a port's read data holds while that port writes.
 */
module hsci_tdpram #(
  parameter ADDR_WIDTH = 15,
  parameter BYTES = 4
) (
  input  logic                    clka,
  input  logic                    rsta,
  input  logic                    ena,
  input  logic [BYTES-1:0]        wea,
  input  logic [ADDR_WIDTH-1:0]   addra,
  input  logic [BYTES*8-1:0]      dina,
  output logic [BYTES*8-1:0]      douta,

  input  logic                    clkb,
  input  logic                    rstb,
  input  logic                    enb,
  input  logic [BYTES-1:0]        web,
  input  logic [ADDR_WIDTH-1:0]   addrb,
  input  logic [BYTES*8-1:0]      dinb,
  output logic [BYTES*8-1:0]      doutb
);

  logic [BYTES-1:0][7:0] mem [0:(2**ADDR_WIDTH)-1];

  logic [BYTES*8-1:0] qa;
  logic [BYTES*8-1:0] qb;

  always_ff @(posedge clka) begin
    if (ena) begin
      if (|wea) begin
        for (int i = 0; i < BYTES; i++) begin
          if (wea[i]) mem[addra][i] <= dina[i*8 +: 8];
        end
      end else begin
        qa <= mem[addra];
      end
    end
  end

  always_ff @(posedge clkb) begin
    if (enb) begin
      if (|web) begin
        for (int i = 0; i < BYTES; i++) begin
          if (web[i]) mem[addrb][i] <= dinb[i*8 +: 8];
        end
      end else begin
        qb <= mem[addrb];
      end
    end
  end

  always_ff @(posedge clka) begin
    if (rsta) begin
      douta <= '0;
    end else begin
      douta <= qa;
    end
  end

  always_ff @(posedge clkb) begin
    if (rstb) begin
      doutb <= '0;
    end else begin
      doutb <= qb;
    end
  end

endmodule
