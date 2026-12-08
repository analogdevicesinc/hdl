###############################################################################
## Copyright (C) 2025 Analog Devices, Inc. All rights reserved.
### SPDX short identifier: ADIBSD
###############################################################################

set_property -dict {PACKAGE_PIN N9   IOSTANDARD LVDS DIFF_TERM_ADV TERM_100} [get_ports tx1_dclk_in_p]      ; ## C22  FMC0_LA18_CC_P   IO_L16P_T2U_N6_QBC_AD3P_67
set_property -dict {PACKAGE_PIN N8   IOSTANDARD LVDS DIFF_TERM_ADV TERM_100} [get_ports tx1_dclk_in_n]      ; ## C23  FMC0_LA18_CC_N   IO_L16N_T2U_N7_QBC_AD3N_67
set_property -dict {PACKAGE_PIN L12  IOSTANDARD LVDS} [get_ports tx1_dclk_out_p]                            ; ## H28  FMC0_LA24_P      IO_L18P_T2U_N10_AD2P_67
set_property -dict {PACKAGE_PIN K12  IOSTANDARD LVDS} [get_ports tx1_dclk_out_n]                            ; ## H29  FMC0_LA24_N      IO_L18N_T2U_N11_AD2N_67
set_property -dict {PACKAGE_PIN L16  IOSTANDARD LVDS} [get_ports tx1_idata_out_p]                           ; ## D23  FMC0_LA23_P      IO_L19P_T3L_N0_DBC_AD9P_67
set_property -dict {PACKAGE_PIN K16  IOSTANDARD LVDS} [get_ports tx1_idata_out_n]                           ; ## D24  FMC0_LA23_N      IO_L19N_T3L_N1_DBC_AD9N_67
set_property -dict {PACKAGE_PIN M15  IOSTANDARD LVDS} [get_ports tx1_qdata_out_p]                           ; ## G24  FMC0_LA22_P      IO_L20P_T3L_N2_AD1P_67
set_property -dict {PACKAGE_PIN M14  IOSTANDARD LVDS} [get_ports tx1_qdata_out_n]                           ; ## G25  FMC0_LA22_N      IO_L20N_T3L_N3_AD1N_67
set_property -dict {PACKAGE_PIN M11  IOSTANDARD LVDS} [get_ports tx1_strobe_out_p]                          ; ## G27  FMC0_LA25_P      IO_L17P_T2U_N8_AD10P_67
set_property -dict {PACKAGE_PIN L11  IOSTANDARD LVDS} [get_ports tx1_strobe_out_n]                          ; ## G28  FMC0_LA25_N      IO_L17N_T2U_N9_AD10N_67

# clocks

create_clock -name tx1_dclk_out   -period  2.034 [get_ports tx1_dclk_in_p]
