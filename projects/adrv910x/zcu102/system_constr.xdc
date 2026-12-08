###############################################################################
## Copyright (C) 2025 Analog Devices, Inc. All rights reserved.
### SPDX short identifier: ADIBSD
###############################################################################

set_property -dict {PACKAGE_PIN P11  IOSTANDARD LVDS DIFF_TERM_ADV TERM_100} [get_ports rx1_dclk_in_p]      ; ## D20  FMC0_LA17_CC_P   IO_L13P_T2L_N0_GC_QBC_67
set_property -dict {PACKAGE_PIN N11  IOSTANDARD LVDS DIFF_TERM_ADV TERM_100} [get_ports rx1_dclk_in_n]      ; ## D21  FMC0_LA17_CC_N   IO_L13N_T2L_N1_GC_QBC_67
set_property -dict {PACKAGE_PIN N13  IOSTANDARD LVDS DIFF_TERM_ADV TERM_100} [get_ports rx1_idata_in_p]     ; ## G21  FMC0_LA20_P      IO_L22P_T3U_N6_DBC_AD0P_67
set_property -dict {PACKAGE_PIN M13  IOSTANDARD LVDS DIFF_TERM_ADV TERM_100} [get_ports rx1_idata_in_n]     ; ## G22  FMC0_LA20_N      IO_L22N_T3U_N7_DBC_AD0N_67
set_property -dict {PACKAGE_PIN L13  IOSTANDARD LVDS DIFF_TERM_ADV TERM_100} [get_ports rx1_qdata_in_p]     ; ## H22  FMC0_LA19_P      IO_L23P_T3U_N8_67
set_property -dict {PACKAGE_PIN K13  IOSTANDARD LVDS DIFF_TERM_ADV TERM_100} [get_ports rx1_qdata_in_n]     ; ## H23  FMC0_LA19_N      IO_L23N_T3U_N9_67
set_property -dict {PACKAGE_PIN P12  IOSTANDARD LVDS DIFF_TERM_ADV TERM_100} [get_ports rx1_strobe_in_p]    ; ## H25  FMC0_LA21_P      IO_L21P_T3L_N4_AD8P_67
set_property -dict {PACKAGE_PIN N12  IOSTANDARD LVDS DIFF_TERM_ADV TERM_100} [get_ports rx1_strobe_in_n]    ; ## H26  FMC0_LA21_N      IO_L21N_T3L_N5_AD8N_67

set_property -dict {PACKAGE_PIN Y4   IOSTANDARD LVCMOS18}                    [get_ports rx2_dclk_in_p]      ; ## G6   FMC0_LA00_CC_P   IO_L13P_T2L_N0_GC_QBC_66
set_property -dict {PACKAGE_PIN Y3   IOSTANDARD LVCMOS18}                    [get_ports rx2_dclk_in_n]      ; ## G7   FMC0_LA00_CC_N   IO_L13N_T2L_N1_GC_QBC_66
set_property -dict {PACKAGE_PIN Y1   IOSTANDARD LVCMOS18}                    [get_ports rx2_idata_in_p]     ; ## G10  FMC0_LA03_N      IO_L22N_T3U_N7_DBC_AD0N_66
set_property -dict {PACKAGE_PIN Y2   IOSTANDARD LVCMOS18}                    [get_ports rx2_idata_in_n]     ; ## G9   FMC0_LA03_P      IO_L22P_T3U_N6_DBC_AD0P_66
set_property -dict {PACKAGE_PIN AA1  IOSTANDARD LVCMOS18}                    [get_ports rx2_qdata_in_p]     ; ## H11  FMC0_LA04_N      IO_L21N_T3L_N5_AD8N_66
set_property -dict {PACKAGE_PIN AA2  IOSTANDARD LVCMOS18}                    [get_ports rx2_qdata_in_n]     ; ## H10  FMC0_LA04_P      IO_L21P_T3L_N4_AD8P_66
set_property -dict {PACKAGE_PIN V1   IOSTANDARD LVCMOS18}                    [get_ports rx2_strobe_in_p]    ; ## H8   FMC0_LA02_N      IO_L23N_T3U_N9_66
set_property -dict {PACKAGE_PIN V2   IOSTANDARD LVCMOS18}                    [get_ports rx2_strobe_in_n]    ; ## H7   FMC0_LA02_P      IO_L23P_T3U_N8_66

set_property -dict {PACKAGE_PIN T8   IOSTANDARD LVDS DIFF_TERM_ADV TERM_100}   [get_ports fpga_ref_clk_p]   ; ## G2   FMC0_CLK1_M2C_P  IO_L12P_T1U_N10_GC_67
set_property -dict {PACKAGE_PIN R8   IOSTANDARD LVDS DIFF_TERM_ADV TERM_100}   [get_ports fpga_ref_clk_n]   ; ## G3   FMC0_CLK1_M2C_N  IO_L12N_T1U_N11_GC_67

set_property -dict {PACKAGE_PIN AA7  IOSTANDARD LVCMOS18}  [get_ports dev_clk_in]                           ; ## H4   FMC0_CLK0_M2C_P  IO_L12P_T1U_N10_GC_66
set_property -dict {PACKAGE_PIN AA6  IOSTANDARD LVCMOS18}  [get_ports sm_fan_tach]                          ; ## H5   FMC0_CLK0_M2C_N  IO_L12N_T1U_N11_GC_66

#set_property -dict {PACKAGE_PIN AB4  IOSTANDARD LVDS} [get_ports fpga_out_p]                                ; ## D8   FMC0_LA01_CC_P   IO_L16P_T2U_N6_QBC_AD3P_66
#set_property -dict {PACKAGE_PIN AC4  IOSTANDARD LVDS} [get_ports fpga_out_n]                                ; ## D9   FMC0_LA01_CC_N   IO_L16N_T2U_N7_QBC_AD3N_66

set_property -dict {PACKAGE_PIN AC7  IOSTANDARD LVDS} [get_ports dev_mcs_fpga_out_p]                        ; ## C18  FMC0_LA14_P      IO_L7P_T1L_N0_QBC_AD13P_66
set_property -dict {PACKAGE_PIN AC6  IOSTANDARD LVDS} [get_ports dev_mcs_fpga_out_n]                        ; ## C19  FMC0_LA14_N      IO_L7N_T1L_N1_QBC_AD13N_66
set_property -dict {PACKAGE_PIN U11  IOSTANDARD LVDS DIFF_TERM_ADV TERM_100} [get_ports fpga_mcs_in_p]      ; ## H37  FMC0_LA32_P      IO_L6P_T0U_N10_AD6P_67
set_property -dict {PACKAGE_PIN T11  IOSTANDARD LVDS DIFF_TERM_ADV TERM_100} [get_ports fpga_mcs_in_n]      ; ## H38  FMC0_LA32_N      IO_L6N_T0U_N11_AD6N_67

set_property -dict {PACKAGE_PIN W5   IOSTANDARD LVCMOS18} [get_ports rx1_enable]                            ; ## C14  FMC0_LA10_P      IO_L15P_T2L_N4_AD11P_66
set_property -dict {PACKAGE_PIN K15  IOSTANDARD LVCMOS18} [get_ports rx2_enable]                            ; ## D27  FMC0_LA26_N      IO_L24N_T3U_N11_67
set_property -dict {PACKAGE_PIN W2   IOSTANDARD LVCMOS18} [get_ports tx1_enable]                            ; ## D14  FMC0_LA09_P      IO_L24P_T3U_N10_66
set_property -dict {PACKAGE_PIN U9   IOSTANDARD LVCMOS18} [get_ports tx1_nb_en]                             ; ## G30  FMC0_LA29_P      IO_L9P_T1L_N4_AD12P_67

set_property -dict {PACKAGE_PIN Y12  IOSTANDARD LVCMOS18} [get_ports dgpio_0]                               ; ## G18  FMC0_LA16_P      IO_L5P_T0U_N8_AD14P_66
set_property -dict {PACKAGE_PIN AA12 IOSTANDARD LVCMOS18} [get_ports dgpio_1]                               ; ## G19  FMC0_LA16_N      IO_L5N_T0U_N9_AD14N_66
set_property -dict {PACKAGE_PIN Y9   IOSTANDARD LVCMOS18} [get_ports dgpio_2]                               ; ## H20  FMC0_LA15_N      IO_L6N_T0U_N11_AD6N_66
set_property -dict {PACKAGE_PIN AB5  IOSTANDARD LVCMOS18} [get_ports dgpio_3]                               ; ## H17  FMC0_LA11_N      IO_L10N_T1U_N7_QBC_AD4N_66
set_property -dict {PACKAGE_PIN W1   IOSTANDARD LVCMOS18} [get_ports dgpio_4]                               ; ## D15  FMC0_LA09_N      IO_L24N_T3U_N11_66
set_property -dict {PACKAGE_PIN W4   IOSTANDARD LVCMOS18} [get_ports dgpio_5]                               ; ## C15  FMC0_LA10_N      IO_L15N_T2L_N5_AD11N_66
set_property -dict {PACKAGE_PIN M10  IOSTANDARD LVCMOS18} [get_ports dgpio_6]                               ; ## C26  FMC0_LA27_P      IO_L15P_T2L_N4_AD11P_67
set_property -dict {PACKAGE_PIN L15  IOSTANDARD LVCMOS18} [get_ports dgpio_7]                               ; ## D26  FMC0_LA26_P      IO_L24P_T3U_N10_67
set_property -dict {PACKAGE_PIN T7   IOSTANDARD LVCMOS18} [get_ports dgpio_8]                               ; ## H31  FMC0_LA28_P      IO_L10P_T1U_N6_QBC_AD4P_67
set_property -dict {PACKAGE_PIN T6   IOSTANDARD LVCMOS18} [get_ports dgpio_9]                               ; ## H32  FMC0_LA28_N      IO_L10N_T1U_N7_QBC_AD4N_67
set_property -dict {PACKAGE_PIN AB6  IOSTANDARD LVCMOS18} [get_ports dgpio_10]                              ; ## H16  FMC0_LA11_P      IO_L10P_T1U_N6_QBC_AD4P_66
set_property -dict {PACKAGE_PIN L10  IOSTANDARD LVCMOS18} [get_ports dgpio_11]                              ; ## C27  FMC0_LA27_N      IO_L15N_T2L_N5_AD11N_67
set_property -dict {PACKAGE_PIN V12  IOSTANDARD LVCMOS18} [get_ports dgpio_12]                              ; ## G36  FMC0_LA33_P      IO_L5P_T0U_N8_AD14P_67
set_property -dict {PACKAGE_PIN V11  IOSTANDARD LVCMOS18} [get_ports dgpio_13]                              ; ## G37  FMC0_LA33_N      IO_L5N_T0U_N9_AD14N_67
set_property -dict {PACKAGE_PIN U5   IOSTANDARD LVCMOS18} [get_ports dgpio_14]                              ; ## H13  FMC0_LA07_P      IO_L18P_T2U_N10_AD2P_66
set_property -dict {PACKAGE_PIN U4   IOSTANDARD LVCMOS18} [get_ports dgpio_15]                              ; ## H14  FMC0_LA07_N      IO_L18N_T2U_N11_AD2N_66
set_property -dict {PACKAGE_PIN AC2  IOSTANDARD LVCMOS18} [get_ports dgpio_16]                              ; ## C10  FMC0_LA06_P      IO_L19P_T3L_N0_DBC_AD9P_66
set_property -dict {PACKAGE_PIN AC1  IOSTANDARD LVCMOS18} [get_ports dgpio_17]                              ; ## C11  FMC0_LA06_N      IO_L19N_T3L_N1_DBC_AD9N_66
set_property -dict {PACKAGE_PIN V4   IOSTANDARD LVCMOS18} [get_ports dgpio_18]                              ; ## G12  FMC0_LA08_P      IO_L17P_T2U_N8_AD10P_66
set_property -dict {PACKAGE_PIN V3   IOSTANDARD LVCMOS18} [get_ports dgpio_19]                              ; ## G13  FMC0_LA08_N      IO_L17N_T2U_N9_AD10N_66

set_property -dict {PACKAGE_PIN W7   IOSTANDARD LVCMOS18} [get_ports spi_clk]                               ; ## G15  FMC0_LA12_P      IO_L9P_T1L_N4_AD12P_66
set_property -dict {PACKAGE_PIN W6   IOSTANDARD LVCMOS18} [get_ports spi_do]                                ; ## G16  FMC0_LA12_N      IO_L9N_T1L_N5_AD12N_66
set_property -dict {PACKAGE_PIN U8   IOSTANDARD LVCMOS18} [get_ports spi_dio]                               ; ## G31  FMC0_LA29_N      IO_L9N_T1L_N5_AD12N_67
set_property -dict {PACKAGE_PIN Y10  IOSTANDARD LVCMOS18} [get_ports spi_en]                                ; ## H19  FMC0_LA15_P      IO_L6P_T0U_N10_AD6P_66

set_property -dict {PACKAGE_PIN AB3  IOSTANDARD LVCMOS18} [get_ports fpga_io_0]                             ; ## D11  FMC0_LA05_P      IO_L20P_T3L_N2_AD1P_66
set_property -dict {PACKAGE_PIN AC3  IOSTANDARD LVCMOS18} [get_ports fpga_io_1]                             ; ## D12  FMC0_LA05_N      IO_L20N_T3L_N3_AD1N_66
set_property -dict {PACKAGE_PIN U6   IOSTANDARD LVCMOS18} [get_ports fpga_io_2]                             ; ## H35  FMC0_LA30_N      IO_L8N_T1L_N3_AD5N_67
set_property -dict {PACKAGE_PIN V6   IOSTANDARD LVCMOS18} [get_ports gp_int]                                ; ## H34  FMC0_LA30_P      IO_L8P_T1L_N2_AD5P_67
set_property -dict {PACKAGE_PIN AB8  IOSTANDARD LVCMOS18} [get_ports mode]                                  ; ## D17  FMC0_LA13_P      IO_L8P_T1L_N2_AD5P_66
set_property -dict {PACKAGE_PIN AC8  IOSTANDARD LVCMOS18} [get_ports reset_trx]                             ; ## D18  FMC0_LA13_N      IO_L8N_T1L_N3_AD5N_66
set_property -dict {PACKAGE_PIN V8   IOSTANDARD LVCMOS18} [get_ports vadj_err]                              ; ## G33  FMC0_LA31_P      IO_L7P_T1L_N0_QBC_AD13P_67
set_property -dict {PACKAGE_PIN V7   IOSTANDARD LVCMOS18} [get_ports platform_status]                       ; ## G34  FMC0_LA31_N      IO_L7N_T1L_N1_QBC_AD13N_67

set_property -dict {PACKAGE_PIN A20  IOSTANDARD LVCMOS33} [get_ports tdd_sync]                              ; ## PMOD0_0 J55.1

set_property UNAVAILABLE_DURING_CALIBRATION TRUE [get_ports tx1_strobe_out_p]
set_property UNAVAILABLE_DURING_CALIBRATION TRUE [get_ports rx1_strobe_in_p]
set_property UNAVAILABLE_DURING_CALIBRATION TRUE [get_ports rx1_strobe_in_n]
set_property UNAVAILABLE_DURING_CALIBRATION TRUE [get_ports tx1_idata_out_p]
set_property UNAVAILABLE_DURING_CALIBRATION TRUE [get_ports rx1_idata_in_p]
set_property UNAVAILABLE_DURING_CALIBRATION TRUE [get_ports rx1_idata_in_n]
set_property UNAVAILABLE_DURING_CALIBRATION TRUE [get_ports rx1_qdata_in_p]
set_property UNAVAILABLE_DURING_CALIBRATION TRUE [get_ports rx1_qdata_in_n]
set_property UNAVAILABLE_DURING_CALIBRATION TRUE [get_ports dgpio_8]

set_property UNAVAILABLE_DURING_CALIBRATION TRUE [get_ports dgpio_16]

# clocks

create_clock -name ref_clk        -period  8.00 [get_ports fpga_ref_clk_p]
create_clock -name rx1_dclk_out   -period  2.034 [get_ports rx1_dclk_in_p]
create_clock -name rx2_dclk_out   -period  12.5 [get_ports rx2_dclk_in_p]

set_property CLOCK_DELAY_GROUP BALANCE_CLOCKS_1 \
  [list [get_nets -of [get_pins i_system_wrapper/system_i/axi_adrv910x/inst/i_if/i_rx_1_phy/i_div_clk_buf/O]] \
        [get_nets -of [get_pins i_system_wrapper/system_i/axi_adrv910x/inst/i_if/i_rx_1_phy/i_clk_buf_fast/O]] \
  ]

set_property CLOCK_DELAY_GROUP BALANCE_CLOCKS_2 \
  [list [get_nets -of [get_pins i_system_wrapper/system_i/axi_adrv910x/inst/i_if/i_rx_2_phy/i_div_clk_buf/O]] \
        [get_nets -of [get_pins i_system_wrapper/system_i/axi_adrv910x/inst/i_if/i_rx_2_phy/i_clk_buf_fast/O]] \
  ]

# debug
set_false_path -to [get_clocks -of_objects [get_pins i_system_wrapper/system_i/clk_wiz_0/inst/mmcme4_adv_inst/CLKOUT0]]
