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

// axi_jesd204_rx replacement for adi_jesd204 STATIC_CONFIG.

module adi_jesd204_static_rx #(
  parameter NUM_LANES = 1,
  parameter NUM_LINKS = 1,
  parameter OCTETS_PER_FRAME = 1,
  parameter FRAMES_PER_MULTIFRAME = 32,
  parameter SCR = 1,
  parameter BUFFER_EARLY_RELEASE = 0,
  parameter LINK_MODE = 1,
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

  output [NUM_LANES-1:0] core_cfg_lanes_disable,
  output [NUM_LINKS-1:0] core_cfg_links_disable,
  output [9:0] core_cfg_octets_per_multiframe,
  output [7:0] core_cfg_octets_per_frame,
  output core_cfg_disable_scrambler,
  output core_cfg_disable_char_replacement,
  output [7:0] core_cfg_frame_align_err_threshold,
  output core_ctrl_err_statistics_reset,
  output [6:0] core_ctrl_err_statistics_mask,

  output [9:0] device_cfg_octets_per_multiframe,
  output [7:0] device_cfg_octets_per_frame,
  output [7:0] device_cfg_beats_per_multiframe,
  output [7:0] device_cfg_lmfc_offset,
  output device_cfg_sysref_oneshot,
  output device_cfg_sysref_disable,
  output device_cfg_buffer_early_release,
  output [7:0] device_cfg_buffer_delay,

  input [1:0] core_status_ctrl_state,
  input [2*NUM_LANES-1:0] core_status_lane_cgs_state,
  input [3*NUM_LANES-1:0] core_status_lane_emb_state,
  input [NUM_LANES-1:0] core_status_lane_ifs_ready,
  input [14*NUM_LANES-1:0] core_status_lane_latency,
  input [8*NUM_LANES-1:0] core_status_lane_frame_align_err_cnt,
  input [32*NUM_LANES-1:0] core_status_err_statistics_cnt,
  input [31:0] status_synth_params0,
  input [31:0] status_synth_params1,
  input [31:0] status_synth_params2,

  input device_event_sysref_alignment_error,
  input device_event_sysref_edge,

  input [2*NUM_LANES-1:0] core_ilas_config_addr,
  input [32*NUM_LANES-1:0] core_ilas_config_data,
  input [NUM_LANES-1:0] core_ilas_config_valid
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

  assign link_state = core_status_ctrl_state;

  assign core_ctrl_err_statistics_reset = 1'b0;
  assign core_ctrl_err_statistics_mask = 7'h0;

  jesd204_rx_static_config #(
    .NUM_LANES (NUM_LANES),
    .NUM_LINKS (NUM_LINKS),
    .OCTETS_PER_FRAME (OCTETS_PER_FRAME),
    .FRAMES_PER_MULTIFRAME (FRAMES_PER_MULTIFRAME),
    .SCR (SCR),
    .BUFFER_EARLY_RELEASE (BUFFER_EARLY_RELEASE),
    .LINK_MODE (LINK_MODE),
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
    .cfg_disable_scrambler (core_cfg_disable_scrambler),
    .cfg_disable_char_replacement (core_cfg_disable_char_replacement),
    .cfg_frame_align_err_threshold (core_cfg_frame_align_err_threshold),
    .device_cfg_octets_per_multiframe (device_cfg_octets_per_multiframe),
    .device_cfg_octets_per_frame (device_cfg_octets_per_frame),
    .device_cfg_beats_per_multiframe (device_cfg_beats_per_multiframe),
    .device_cfg_lmfc_offset (device_cfg_lmfc_offset),
    .device_cfg_sysref_oneshot (device_cfg_sysref_oneshot),
    .device_cfg_sysref_disable (device_cfg_sysref_disable),
    .device_cfg_buffer_early_release (device_cfg_buffer_early_release),
    .device_cfg_buffer_delay (device_cfg_buffer_delay));

endmodule
