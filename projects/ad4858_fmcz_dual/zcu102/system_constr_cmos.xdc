###############################################################################
## Copyright (C) 2024, 2026 Analog Devices, Inc. All rights reserved.
### SPDX short identifier: ADIBSD
###############################################################################

# ADC 0 - FMC_HPC0
set_property -dict {PACKAGE_PIN AC2  IOSTANDARD LVCMOS18} [get_ports adc_0_lvds_cmos_n] ; ##  C10  FMC_HPC0_LA06_P
set_property -dict {PACKAGE_PIN AC1  IOSTANDARD LVCMOS18} [get_ports adc_0_busy]         ; ##  C11  FMC_HPC0_LA06_N
set_property -dict {PACKAGE_PIN AB4  IOSTANDARD LVCMOS18} [get_ports {adc_0_sdo[0]}]     ; ##  D08  FMC_HPC0_LA01_CC_P
set_property -dict {PACKAGE_PIN W4   IOSTANDARD LVCMOS18} [get_ports {adc_0_sdo[1]}]     ; ##  C15  FMC_HPC0_LA10_N
set_property -dict {PACKAGE_PIN AC4  IOSTANDARD LVCMOS18} [get_ports {adc_0_sdo[2]}]     ; ##  D09  FMC_HPC0_LA01_CC_N
set_property -dict {PACKAGE_PIN AC7  IOSTANDARD LVCMOS18} [get_ports {adc_0_sdo[3]}]     ; ##  C18  FMC_HPC0_LA14_P
set_property -dict {PACKAGE_PIN AB3  IOSTANDARD LVCMOS18} [get_ports {adc_0_sdo[4]}]     ; ##  D11  FMC_HPC0_LA05_P
set_property -dict {PACKAGE_PIN M10  IOSTANDARD LVCMOS18} [get_ports {adc_0_sdo[5]}]     ; ##  C26  FMC_HPC0_LA27_P
set_property -dict {PACKAGE_PIN AC3  IOSTANDARD LVCMOS18} [get_ports {adc_0_sdo[6]}]     ; ##  D12  FMC_HPC0_LA05_N
set_property -dict {PACKAGE_PIN L10  IOSTANDARD LVCMOS18} [get_ports {adc_0_sdo[7]}]     ; ##  C27  FMC_HPC0_LA27_N
set_property -dict {PACKAGE_PIN W2   IOSTANDARD LVCMOS18} [get_ports adc_0_csck]         ; ##  D14  FMC_HPC0_LA09_P
set_property -dict {PACKAGE_PIN AB8  IOSTANDARD LVCMOS18} [get_ports adc_0_csdio]        ; ##  D17  FMC_HPC0_LA13_P
set_property -dict {PACKAGE_PIN AC8  IOSTANDARD LVCMOS18} [get_ports adc_0_cs_n]         ; ##  D18  FMC_HPC0_LA13_N
set_property -dict {PACKAGE_PIN P11  IOSTANDARD LVCMOS18} [get_ports adc_0_scki]         ; ##  D20  FMC_HPC0_LA17_CC_P
set_property -dict {PACKAGE_PIN N11  IOSTANDARD LVCMOS18} [get_ports adc_0_scko]         ; ##  D21  FMC_HPC0_LA17_CC_N
set_property -dict {PACKAGE_PIN K15  IOSTANDARD LVCMOS18} [get_ports adc_0_csdo]         ; ##  D27  FMC_HPC0_LA26_N
set_property -dict {PACKAGE_PIN V2   IOSTANDARD LVCMOS18} [get_ports adc_0_cnv]          ; ##  H07  FMC_HPC0_LA02_P
set_property -dict {PACKAGE_PIN V1   IOSTANDARD LVCMOS18} [get_ports adc_0_pd]           ; ##  H08  FMC_HPC0_LA02_N

# ADC 1 - FMC_HPC1
set_property -dict {PACKAGE_PIN AH2  IOSTANDARD LVCMOS18} [get_ports adc_1_lvds_cmos_n] ; ##  C10  FMC_HPC1_LA06_P
set_property -dict {PACKAGE_PIN AJ2  IOSTANDARD LVCMOS18} [get_ports adc_1_busy]         ; ##  C11  FMC_HPC1_LA06_N
set_property -dict {PACKAGE_PIN AJ6  IOSTANDARD LVCMOS18} [get_ports {adc_1_sdo[0]}]     ; ##  D08  FMC_HPC1_LA01_CC_P
set_property -dict {PACKAGE_PIN AJ4  IOSTANDARD LVCMOS18} [get_ports {adc_1_sdo[1]}]     ; ##  C15  FMC_HPC1_LA10_N
set_property -dict {PACKAGE_PIN AJ5  IOSTANDARD LVCMOS18} [get_ports {adc_1_sdo[2]}]     ; ##  D09  FMC_HPC1_LA01_CC_N
set_property -dict {PACKAGE_PIN AH7  IOSTANDARD LVCMOS18} [get_ports {adc_1_sdo[3]}]     ; ##  C18  FMC_HPC1_LA14_P
set_property -dict {PACKAGE_PIN AG3  IOSTANDARD LVCMOS18} [get_ports {adc_1_sdo[4]}]     ; ##  D11  FMC_HPC1_LA05_P
set_property -dict {PACKAGE_PIN U10  IOSTANDARD LVCMOS18} [get_ports {adc_1_sdo[5]}]     ; ##  C26  FMC_HPC1_LA27_P
set_property -dict {PACKAGE_PIN AH3  IOSTANDARD LVCMOS18} [get_ports {adc_1_sdo[6]}]     ; ##  D12  FMC_HPC1_LA05_N
set_property -dict {PACKAGE_PIN T10  IOSTANDARD LVCMOS18} [get_ports {adc_1_sdo[7]}]     ; ##  C27  FMC_HPC1_LA27_N
set_property -dict {PACKAGE_PIN AE2  IOSTANDARD LVCMOS18} [get_ports adc_1_csck]         ; ##  D14  FMC_HPC1_LA09_P
set_property -dict {PACKAGE_PIN AG8  IOSTANDARD LVCMOS18} [get_ports adc_1_csdio]        ; ##  D17  FMC_HPC1_LA13_P
set_property -dict {PACKAGE_PIN AH8  IOSTANDARD LVCMOS18} [get_ports adc_1_cs_n]         ; ##  D18  FMC_HPC1_LA13_N
set_property -dict {PACKAGE_PIN Y5   IOSTANDARD LVCMOS18} [get_ports adc_1_scki]         ; ##  D20  FMC_HPC1_LA17_CC_P
set_property -dict {PACKAGE_PIN AA5  IOSTANDARD LVCMOS18} [get_ports adc_1_scko]         ; ##  D21  FMC_HPC1_LA17_CC_N
set_property -dict {PACKAGE_PIN R12  IOSTANDARD LVCMOS18} [get_ports adc_1_csdo]         ; ##  D27  FMC_HPC1_LA26_N
set_property -dict {PACKAGE_PIN AD2  IOSTANDARD LVCMOS18} [get_ports adc_1_cnv]          ; ##  H07  FMC_HPC1_LA02_P
set_property -dict {PACKAGE_PIN AD1  IOSTANDARD LVCMOS18} [get_ports adc_1_pd]           ; ##  H08  FMC_HPC1_LA02_N

# scko is on the N side of a clock capable pair, it cannot reach a BUFG directly
set_property CLOCK_DEDICATED_ROUTE FALSE [get_nets {adc_0_scko_IBUF}]
set_property CLOCK_DEDICATED_ROUTE FALSE [get_nets {adc_1_scko_IBUF}]

# scko_0: echoed clock from ADC 0 (CMOS, 100 MHz max)
create_clock -name scko_cmos_0 -period 10 [get_ports adc_0_scko]
# scko_1: echoed clock from ADC 1 (CMOS, 100 MHz max)
create_clock -name scko_cmos_1 -period 10 [get_ports adc_1_scko]

set_max_delay -from [get_clocks scko_cmos_0] -to [get_clocks -of_objects [get_pins i_system_wrapper/system_i/adc_clkgen/inst/i_mmcm_drp/i_mmcme4/CLKOUT0]] 10.0
set_min_delay -from [get_clocks scko_cmos_0] -to [get_clocks -of_objects [get_pins i_system_wrapper/system_i/adc_clkgen/inst/i_mmcm_drp/i_mmcme4/CLKOUT0]] 1.0
set_max_delay -from [get_clocks scko_cmos_1] -to [get_clocks -of_objects [get_pins i_system_wrapper/system_i/adc_clkgen/inst/i_mmcm_drp/i_mmcme4/CLKOUT0]] 10.0
set_min_delay -from [get_clocks scko_cmos_1] -to [get_clocks -of_objects [get_pins i_system_wrapper/system_i/adc_clkgen/inst/i_mmcm_drp/i_mmcme4/CLKOUT0]] 1.0
set_max_delay -from [get_clocks -of_objects [get_pins i_system_wrapper/system_i/adc_clkgen/inst/i_mmcm_drp/i_mmcme4/CLKOUT0]] -to [get_clocks scko_cmos_0] 10.0
set_min_delay -from [get_clocks -of_objects [get_pins i_system_wrapper/system_i/adc_clkgen/inst/i_mmcm_drp/i_mmcme4/CLKOUT0]] -to [get_clocks scko_cmos_0] 1.0
set_max_delay -from [get_clocks -of_objects [get_pins i_system_wrapper/system_i/adc_clkgen/inst/i_mmcm_drp/i_mmcme4/CLKOUT0]] -to [get_clocks scko_cmos_1] 10.0
set_min_delay -from [get_clocks -of_objects [get_pins i_system_wrapper/system_i/adc_clkgen/inst/i_mmcm_drp/i_mmcme4/CLKOUT0]] -to [get_clocks scko_cmos_1] 1.0
