// ***************************************************************************
// ***************************************************************************
// Copyright (C) 2026 Analog Devices, Inc. All rights reserved.
// Short identifier: ADIJESD204
//
// The ADI JESD204 Core is released under the following license, which is
// different than all other HDL cores in this repository.
//
// Please read this, and understand the freedoms and responsibilities you have by
// using this source code/core.
//
// The JESD204 HDL, is copyright (C) 2016-2026 Analog Devices Inc.
//
// This core is free software, you can use run, copy, study, change, ask questions
// about and improve this core. Distribution of source, or resulting binaries
// (including those inside an FPGA or ASIC) require you to release the source of
// the entire project (excluding the system libraries provide by the
// tools/compiler/FPGA vendor). These are the terms of the GNU General Public
// License version 2 as published by the Free Software Foundation.
//
// This core  is distributed in the hope that it will be useful, but WITHOUT ANY
// WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A
// PARTICULAR PURPOSE. See the GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License version 2
// along with this source code, and binary. If not, see
// <http://www.gnu.org/licenses/>.
//
// Commercial licenses (with commercial support) of this JESD204 core are also
// available under terms different than the General Public License (e.g. they do
// not require you to accompany any image (FPGA or ASIC) using the JESD204 core
// with any corresponding source code). For these alternate terms you must
// purchase a license from Analog Devices Technology Licensing Office. Users
// interested in such a license should contact jesd204-licensing@analog.com for
// more information. This commercial license is sub-licensable (if you purchase
// chips from Analog Devices, incorporate them into your PCB level product, and
// purchase a JESD204 license, end users of your product will also have a license
// to use this core in a commercial setting without releasing their source code).
//
// In addition, we kindly ask you to acknowledge ADI in any program, application
// or publication in which you use this JESD204 HDL core. (You are not required to
// do so; it is up to your common sense to decide whether you want to comply with
// this request or not.) For general publications, we suggest referencing: "The
// design and implementation of the JESD204 HDL Core used in this project is
// copyright (C) 2016-2026, Analog Devices, Inc."
// ***************************************************************************
// ***************************************************************************

`timescale 1ns / 100ps

// Galois LFSR with a serial data input, unrolled to shift up to MAX_SHIFT_CNT
// bits per clock. The LSb of the shift register holds the oldest bit.
//
// The feedback bit is XORed into the taps set in FEEDBACK_POLYNOMIAL and the
// input bit into the taps set in DATA_POLYNOMIAL. Using the same polynomial
// for both gives a parity generator (TX FEC); using different ones gives the
// premultiplied syndrome computation (RX FEC).
module lfsr_input #(
  parameter LFSR_WIDTH = 26,
  parameter [LFSR_WIDTH:1] RESET_VAL = {LFSR_WIDTH{1'b0}},
  // Polynomials are bit-reversed: index k holds the coefficient of
  // x^(LFSR_WIDTH-k), and the x^LFSR_WIDTH term is implicit.
  parameter [LFSR_WIDTH:1] FEEDBACK_POLYNOMIAL = {LFSR_WIDTH{1'b0}},
  parameter [LFSR_WIDTH:1] DATA_POLYNOMIAL = FEEDBACK_POLYNOMIAL,
  parameter MAX_SHIFT_CNT = 64
) (
  input  wire                              clk,
  input  wire                              rst,

  input  wire                              load_en,
  input  wire  [LFSR_WIDTH:1]              load_data,
  input  wire                              shift_en,
  // Number of bits to shift - 1
  input  wire  [$clog2(MAX_SHIFT_CNT)-1:0] shift_cnt,
  input  wire  [MAX_SHIFT_CNT-1:0]         data_in,

  // One cycle after shift_en = 1,
  //   data_out[shift_cnt:0] contains the next shift_cnt + 1 output bits
  //   data_out[MAX_SHIFT_CNT-1:shift_cnt+1] is undefined
  output logic [MAX_SHIFT_CNT-1:0]         data_out,
  // Shift register value one cycle after shift_en or load_en is asserted
  output logic [LFSR_WIDTH:1]              shift_reg,
  // shift_reg_next[n] is the shift register value after n + 1 shifts.
  // Combinational from the internal state, so it is valid while shift_en is low.
  output logic [LFSR_WIDTH:1]              shift_reg_next[MAX_SHIFT_CNT-1:0]
);

  function automatic [LFSR_WIDTH:1] lfsr_galois_next(
    input [LFSR_WIDTH:1] cur,
    input                next_data_in);

    int  ii;
    reg  feedback;

    feedback = cur[1];
    lfsr_galois_next[LFSR_WIDTH] = next_data_in ^ feedback;
    for (ii = LFSR_WIDTH-1; ii > 0; ii = ii-1) begin : shift_reg_gen
      lfsr_galois_next[ii] = cur[ii+1] ^
                             (feedback & FEEDBACK_POLYNOMIAL[ii]) ^
                             (next_data_in & DATA_POLYNOMIAL[ii]);
    end
  endfunction

  logic [LFSR_WIDTH:1]      shift_reg_in_start;
  logic [LFSR_WIDTH:1]      shift_reg_in_next[MAX_SHIFT_CNT-1:0];
  logic [MAX_SHIFT_CNT-1:0] data_out_next;

  genvar jj;
  for (jj = 0; jj < MAX_SHIFT_CNT; jj = jj + 1) begin : shift_gen
    if (jj == 0) begin : zero_gen
      assign shift_reg_in_next[jj] = shift_reg_in_start;
    end else begin : non_zero_gen
      assign shift_reg_in_next[jj] = shift_reg_next[jj-1];
    end

    assign data_out_next[jj] = shift_reg_in_next[jj][1];
    assign shift_reg_next[jj] = lfsr_galois_next(shift_reg_in_next[jj], data_in[jj]);
  end

  // load_en and shift_en take opposite priority in the two registers below.
  // When both are high, the internal state restarts from load_data while
  // shift_reg captures the result of the final shift. This lets the FEC
  // encoder and decoder close one codeword and start the next on the same
  // clock without a gap cycle.
  always @(posedge clk) begin
    if (rst) begin
      shift_reg_in_start <= RESET_VAL;
    end else if (load_en) begin
      shift_reg_in_start <= load_data;
    end else if (shift_en) begin
      shift_reg_in_start <= shift_reg_next[shift_cnt];
    end
  end

  always @(posedge clk) begin
    if (rst) begin
      shift_reg <= RESET_VAL;
    end else if (shift_en) begin
      shift_reg <= shift_reg_next[shift_cnt];
      data_out <= data_out_next;
    end else if (load_en) begin
      shift_reg <= load_data;
    end
  end

endmodule
