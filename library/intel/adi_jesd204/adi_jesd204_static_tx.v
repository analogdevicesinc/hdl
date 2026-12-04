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


`timescale 1ns/100ps

// axi_jesd204_tx replacement for adi_jesd204 STATIC_CONFIG.

module adi_jesd204_static_tx #(
  parameter NUM_LANES = 1,
  parameter NUM_LINKS = 1,
  parameter OCTETS_PER_FRAME = 1,
  parameter FRAMES_PER_MULTIFRAME = 32,
  parameter NUM_CONVERTERS = 1,
  parameter N = 16,
  parameter NP = 16,
  parameter SAMPLES_PER_FRAME = 1,
  parameter HIGH_DENSITY = 0,
  parameter SCR = 1,
  parameter LINK_MODE = 1,
  parameter SUBCLASSV = 1,
  parameter SYSREF_DISABLE = 0,
  parameter LMFC_OFFSET = 0,
  parameter DATA_PATH_WIDTH = 4,
  parameter TPL_DATA_PATH_WIDTH = 4
) (
  input core_clk,
  input device_clk,

  input core_reset_ext,
  output core_reset,
  output device_reset,

  // asynchronous, from a GPIO
  input link_en,
  // core_clk domain
  output [1:0] link_state,

  output [9:0] core_cfg_octets_per_multiframe,
  output core_cfg_continuous_cgs,
  output core_cfg_continuous_ilas,
  output core_cfg_disable_char_replacement,
  output core_cfg_disable_scrambler,
  output [NUM_LANES-1:0] core_cfg_lanes_disable,
  output [NUM_LINKS-1:0] core_cfg_links_disable,
  output [7:0] core_cfg_mframes_per_ilas,
  output [7:0] core_cfg_octets_per_frame,
  output core_cfg_skip_ilas,

  output [9:0] device_cfg_octets_per_multiframe,
  output [7:0] device_cfg_octets_per_frame,
  output [7:0] device_cfg_beats_per_multiframe,
  output [7:0] device_cfg_lmfc_offset,
  output device_cfg_sysref_disable,
  output device_cfg_sysref_oneshot,

  output core_ctrl_manual_sync_request,

  input [1:0] core_ilas_config_addr,
  output [NUM_LANES*DATA_PATH_WIDTH*8-1:0] core_ilas_config_data,
  input core_ilas_config_rd,

  input device_event_sysref_alignment_error,
  input device_event_sysref_edge,

  input [1:0] core_status_state,
  input [NUM_LINKS-1:0] core_status_sync,
  input [31:0] status_synth_params0,
  input [31:0] status_synth_params1,
  input [31:0] status_synth_params2
);

  wire reset_async = core_reset_ext | ~link_en;

  ad_rst i_core_rst (
    .rst_async (reset_async),
    .clk (core_clk),
    .rstn (),
    .rst (core_reset));

  ad_rst i_device_rst (
    .rst_async (reset_async),
    .clk (device_clk),
    .rstn (),
    .rst (device_reset));

  assign link_state = core_status_state;

  assign core_ctrl_manual_sync_request = 1'b0;

  jesd204_tx_static_config #(
    .NUM_LANES (NUM_LANES),
    .NUM_LINKS (NUM_LINKS),
    .OCTETS_PER_FRAME (OCTETS_PER_FRAME),
    .FRAMES_PER_MULTIFRAME (FRAMES_PER_MULTIFRAME),
    .NUM_CONVERTERS (NUM_CONVERTERS),
    .N (N),
    .NP (NP),
    .SAMPLES_PER_FRAME (SAMPLES_PER_FRAME),
    .HIGH_DENSITY (HIGH_DENSITY),
    .SCR (SCR),
    .LINK_MODE (LINK_MODE),
    .SUBCLASSV (SUBCLASSV),
    .SYSREF_DISABLE (SYSREF_DISABLE),
    .SYSREF_ONE_SHOT (0),
    .LMFC_OFFSET (LMFC_OFFSET),
    .DATA_PATH_WIDTH (DATA_PATH_WIDTH),
    .TPL_DATA_PATH_WIDTH (TPL_DATA_PATH_WIDTH)
  ) i_cfg (
    .clk (core_clk),
    .cfg_lanes_disable (core_cfg_lanes_disable),
    .cfg_links_disable (core_cfg_links_disable),
    .cfg_octets_per_multiframe (core_cfg_octets_per_multiframe),
    .cfg_octets_per_frame (core_cfg_octets_per_frame),
    .cfg_continuous_cgs (core_cfg_continuous_cgs),
    .cfg_continuous_ilas (core_cfg_continuous_ilas),
    .cfg_skip_ilas (core_cfg_skip_ilas),
    .cfg_mframes_per_ilas (core_cfg_mframes_per_ilas),
    .cfg_disable_char_replacement (core_cfg_disable_char_replacement),
    .cfg_disable_scrambler (core_cfg_disable_scrambler),
    .device_cfg_octets_per_multiframe (device_cfg_octets_per_multiframe),
    .device_cfg_octets_per_frame (device_cfg_octets_per_frame),
    .device_cfg_beats_per_multiframe (device_cfg_beats_per_multiframe),
    .device_cfg_lmfc_offset (device_cfg_lmfc_offset),
    .device_cfg_sysref_oneshot (device_cfg_sysref_oneshot),
    .device_cfg_sysref_disable (device_cfg_sysref_disable),
    .ilas_config_rd (core_ilas_config_rd),
    .ilas_config_addr (core_ilas_config_addr),
    .ilas_config_data (core_ilas_config_data));

endmodule
