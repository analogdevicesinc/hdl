// ***************************************************************************
// ***************************************************************************
// Copyright (C) 2026 Analog Devices, Inc. All rights reserved.
// SPDX short identifier: ADIBSD
// ***************************************************************************
// ***************************************************************************

`timescale 1ns/1ps

// Single-rate behaviour of the pad registers as bsync_generator uses them,
// so the testbench runs without the UNISIM library.

module IDDRE1 #(
  parameter DDR_CLK_EDGE = "SAME_EDGE",
  parameter [0:0] IS_CB_INVERTED = 1'b0,
  parameter [0:0] IS_C_INVERTED = 1'b0
) (
  output reg Q1,
  output reg Q2,
  input      C,
  input      CB,
  input      D,
  input      R
);

  always @(posedge C) begin
    Q1 <= D;
    Q2 <= D;
  end

endmodule

module ODDRE1 #(
  parameter SIM_DEVICE = "ULTRASCALE"
) (
  output reg Q,
  input      C,
  input      D1,
  input      D2,
  input      SR
);

  always @(posedge C) begin
    Q <= D1;
  end

endmodule
