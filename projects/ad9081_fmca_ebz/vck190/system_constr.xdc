###############################################################################
## Copyright (C) 2021-2024, 2026 Analog Devices, Inc. All rights reserved.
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

#
## mxfe
#

set_property         -dict {PACKAGE_PIN BB16  IOSTANDARD LVCMOS15                                     } [get_ports agc0[0]          ]    ; ## FMC0_LA17_CC_P      IO_L13P_T2L_N0_GC_QBC_67
set_property         -dict {PACKAGE_PIN BC16  IOSTANDARD LVCMOS15                                     } [get_ports agc0[1]          ]    ; ## FMC0_LA17_CC_N      IO_L13N_T2L_N1_GC_QBC_67
set_property         -dict {PACKAGE_PIN BE17  IOSTANDARD LVCMOS15                                     } [get_ports agc1[0]          ]    ; ## FMC0_LA18_CC_P      IO_L16P_T2U_N6_QBC_AD3P_67
set_property         -dict {PACKAGE_PIN BD17  IOSTANDARD LVCMOS15                                     } [get_ports agc1[1]          ]    ; ## FMC0_LA18_CC_N      IO_L16N_T2U_N7_QBC_AD3N_67
set_property         -dict {PACKAGE_PIN BE16  IOSTANDARD LVCMOS15                                     } [get_ports agc2[0]          ]    ; ## FMC0_LA20_P         IO_L22P_T3U_N6_DBC_AD0P_67
set_property         -dict {PACKAGE_PIN BF17  IOSTANDARD LVCMOS15                                     } [get_ports agc2[1]          ]    ; ## FMC0_LA20_N         IO_L22N_T3U_N7_DBC_AD0N_67
set_property         -dict {PACKAGE_PIN BE19  IOSTANDARD LVCMOS15                                     } [get_ports agc3[0]          ]    ; ## FMC0_LA21_P         IO_L21P_T3L_N4_AD8P_67
set_property         -dict {PACKAGE_PIN BD19  IOSTANDARD LVCMOS15                                     } [get_ports agc3[1]          ]    ; ## FMC0_LA21_N         IO_L21N_T3L_N5_AD8N_67
set_property         -dict {PACKAGE_PIN BD24  IOSTANDARD LVDS15   DIFF_TERM_ADV TERM_100              } [get_ports clkin10_n        ]    ; ## FMC0_CLK2_IO_N      IO_L13N_T2L_N1_GC_QBC_66
set_property         -dict {PACKAGE_PIN BD23  IOSTANDARD LVDS15   DIFF_TERM_ADV TERM_100              } [get_ports clkin10_p        ]    ; ## FMC0_CLK2_IO_P      IO_L13P_T2L_N0_GC_QBC_66
set_property         -dict {PACKAGE_PIN AP18  IOSTANDARD LVDS15   DIFF_TERM_ADV TERM_100              } [get_ports clkin6_n         ]    ; ## FMC0_CLK1_M2C_N     IO_L12N_T1U_N11_GC_67
set_property         -dict {PACKAGE_PIN AP19  IOSTANDARD LVDS15   DIFF_TERM_ADV TERM_100              } [get_ports clkin6_p         ]    ; ## FMC0_CLK1_M2C_P     IO_L12P_T1U_N10_GC_67
set_property         -dict {PACKAGE_PIN K14                                                                 } [get_ports fpga_refclk_in_n ]    ; ## FMC1_GBTCLK1_M2C_C_N GTY_REFCLKN1_202
set_property         -dict {PACKAGE_PIN K15                                                                 } [get_ports fpga_refclk_in_p ]    ; ## FMC1_GBTCLK1_M2C_C_P GTY_REFCLKP1_202

# lanes 0-3: quad 202, lanes 4-7: quad 204
set_property         -dict {PACKAGE_PIN V1                                                                  } [get_ports rx_data_n[0]     ]    ; ## FMC1_DP4_M2C_N       GTY_RXN0_202
set_property         -dict {PACKAGE_PIN V2                                                                  } [get_ports rx_data_p[0]     ]    ; ## FMC1_DP4_M2C_P       GTY_RXP0_202
set_property         -dict {PACKAGE_PIN U3                                                                  } [get_ports rx_data_n[1]     ]    ; ## FMC1_DP5_M2C_N       GTY_RXN1_202
set_property         -dict {PACKAGE_PIN U4                                                                  } [get_ports rx_data_p[1]     ]    ; ## FMC1_DP5_M2C_P       GTY_RXP1_202
set_property         -dict {PACKAGE_PIN T1                                                                  } [get_ports rx_data_n[2]     ]    ; ## FMC1_DP6_M2C_N       GTY_RXN2_202
set_property         -dict {PACKAGE_PIN T2                                                                  } [get_ports rx_data_p[2]     ]    ; ## FMC1_DP6_M2C_P       GTY_RXP2_202
set_property         -dict {PACKAGE_PIN R3                                                                  } [get_ports rx_data_n[3]     ]    ; ## FMC1_DP7_M2C_N       GTY_RXN3_202
set_property         -dict {PACKAGE_PIN R4                                                                  } [get_ports rx_data_p[3]     ]    ; ## FMC1_DP7_M2C_P       GTY_RXP3_202
set_property         -dict {PACKAGE_PIN K1                                                                  } [get_ports rx_data_n[4]     ]    ; ## FMC2_DP0_M2C_N       GTY_RXN0_204
set_property         -dict {PACKAGE_PIN K2                                                                  } [get_ports rx_data_p[4]     ]    ; ## FMC2_DP0_M2C_P       GTY_RXP0_204
set_property         -dict {PACKAGE_PIN J3                                                                  } [get_ports rx_data_n[5]     ]    ; ## FMC2_DP1_M2C_N       GTY_RXN1_204
set_property         -dict {PACKAGE_PIN J4                                                                  } [get_ports rx_data_p[5]     ]    ; ## FMC2_DP1_M2C_P       GTY_RXP1_204
set_property         -dict {PACKAGE_PIN H1                                                                  } [get_ports rx_data_n[6]     ]    ; ## FMC2_DP2_M2C_N       GTY_RXN2_204
set_property         -dict {PACKAGE_PIN H2                                                                  } [get_ports rx_data_p[6]     ]    ; ## FMC2_DP2_M2C_P       GTY_RXP2_204
set_property         -dict {PACKAGE_PIN H5                                                                  } [get_ports rx_data_n[7]     ]    ; ## FMC2_DP3_M2C_N       GTY_RXN3_204
set_property         -dict {PACKAGE_PIN H6                                                                  } [get_ports rx_data_p[7]     ]    ; ## FMC2_DP3_M2C_P       GTY_RXP3_204
set_property         -dict {PACKAGE_PIN V6                                                                  } [get_ports tx_data_n[0]     ]    ; ## FMC1_DP4_C2M_N       GTY_TXN0_202
set_property         -dict {PACKAGE_PIN V7                                                                  } [get_ports tx_data_p[0]     ]    ; ## FMC1_DP4_C2M_P       GTY_TXP0_202
set_property         -dict {PACKAGE_PIN U8                                                                  } [get_ports tx_data_n[1]     ]    ; ## FMC1_DP5_C2M_N       GTY_TXN1_202
set_property         -dict {PACKAGE_PIN U9                                                                  } [get_ports tx_data_p[1]     ]    ; ## FMC1_DP5_C2M_P       GTY_TXP1_202
set_property         -dict {PACKAGE_PIN T6                                                                  } [get_ports tx_data_n[2]     ]    ; ## FMC1_DP6_C2M_N       GTY_TXN2_202
set_property         -dict {PACKAGE_PIN T7                                                                  } [get_ports tx_data_p[2]     ]    ; ## FMC1_DP6_C2M_P       GTY_TXP2_202
set_property         -dict {PACKAGE_PIN R8                                                                  } [get_ports tx_data_n[3]     ]    ; ## FMC1_DP7_C2M_N       GTY_TXN3_202
set_property         -dict {PACKAGE_PIN R9                                                                  } [get_ports tx_data_p[3]     ]    ; ## FMC1_DP7_C2M_P       GTY_TXP3_202
set_property         -dict {PACKAGE_PIN K6                                                                  } [get_ports tx_data_n[4]     ]    ; ## FMC2_DP0_C2M_N       GTY_TXN0_204
set_property         -dict {PACKAGE_PIN K7                                                                  } [get_ports tx_data_p[4]     ]    ; ## FMC2_DP0_C2M_P       GTY_TXP0_204
set_property         -dict {PACKAGE_PIN K10                                                                 } [get_ports tx_data_n[5]     ]    ; ## FMC2_DP1_C2M_N       GTY_TXN1_204
set_property         -dict {PACKAGE_PIN K11                                                                 } [get_ports tx_data_p[5]     ]    ; ## FMC2_DP1_C2M_P       GTY_TXP1_204
set_property         -dict {PACKAGE_PIN J8                                                                  } [get_ports tx_data_n[6]     ]    ; ## FMC2_DP2_C2M_N       GTY_TXN2_204
set_property         -dict {PACKAGE_PIN J9                                                                  } [get_ports tx_data_p[6]     ]    ; ## FMC2_DP2_C2M_P       GTY_TXP2_204
set_property         -dict {PACKAGE_PIN H10                                                                 } [get_ports tx_data_n[7]     ]    ; ## FMC2_DP3_C2M_N       GTY_TXN3_204
set_property         -dict {PACKAGE_PIN H11                                                                 } [get_ports tx_data_p[7]     ]    ; ## FMC2_DP3_C2M_P       GTY_TXP3_204

# SYNC~ of link n. Placeholder pins, update them for the board
set_property         -dict {PACKAGE_PIN AY25  IOSTANDARD LVDS15   DIFF_TERM_ADV TERM_100                    } [get_ports fpga_syncin_n[0] ]    ; ## FMC1_LA02_N          IO_L17N_N5P5_M2P35_706
set_property         -dict {PACKAGE_PIN AW24  IOSTANDARD LVDS15   DIFF_TERM_ADV TERM_100                    } [get_ports fpga_syncin_p[0] ]    ; ## FMC1_LA02_P          IO_L17P_N5P4_M2P34_706
set_property         -dict {PACKAGE_PIN AW21  IOSTANDARD LVDS15   DIFF_TERM_ADV TERM_100                    } [get_ports fpga_syncin_n[1] ]    ; ## FMC1_LA03_N          IO_L14N_N4P5_M2P29_706
set_property         -dict {PACKAGE_PIN AV22  IOSTANDARD LVDS15   DIFF_TERM_ADV TERM_100                    } [get_ports fpga_syncin_p[1] ]    ; ## FMC1_LA03_P          IO_L14P_N4P4_M2P28_706
set_property         -dict {PACKAGE_PIN BB19  IOSTANDARD LVDS15   DIFF_TERM_ADV TERM_100                    } [get_ports fpga_syncin_n[2] ]    ; ## FMC1_LA23_N          IO_L1N_N0P3_M2P57_707
set_property         -dict {PACKAGE_PIN BB20  IOSTANDARD LVDS15   DIFF_TERM_ADV TERM_100                    } [get_ports fpga_syncin_p[2] ]    ; ## FMC1_LA23_P          IO_L1P_N0P2_M2P56_707
set_property         -dict {PACKAGE_PIN BA19  IOSTANDARD LVDS15   DIFF_TERM_ADV TERM_100                    } [get_ports fpga_syncin_n[3] ]    ; ## FMC1_LA24_N          IO_L5N_N1P5_M2P65_707
set_property         -dict {PACKAGE_PIN BA20  IOSTANDARD LVDS15   DIFF_TERM_ADV TERM_100                    } [get_ports fpga_syncin_p[3] ]    ; ## FMC1_LA24_P          IO_L5P_N1P4_M2P64_707
set_property         -dict {PACKAGE_PIN BG13  IOSTANDARD LVDS15   DIFF_TERM_ADV TERM_100                    } [get_ports fpga_syncin_n[4] ]    ; ## FMC2_LA02_N          IO_L0N_XCC_N0P1_M2P109_708
set_property         -dict {PACKAGE_PIN BF14  IOSTANDARD LVDS15   DIFF_TERM_ADV TERM_100                    } [get_ports fpga_syncin_p[4] ]    ; ## FMC2_LA02_P          IO_L0P_XCC_N0P0_M2P108_708
set_property         -dict {PACKAGE_PIN BF12  IOSTANDARD LVDS15   DIFF_TERM_ADV TERM_100                    } [get_ports fpga_syncin_n[5] ]    ; ## FMC2_LA03_N          IO_L2N_N0P5_M2P113_708
set_property         -dict {PACKAGE_PIN BE11  IOSTANDARD LVDS15   DIFF_TERM_ADV TERM_100                    } [get_ports fpga_syncin_p[5] ]    ; ## FMC2_LA03_P          IO_L2P_N0P4_M2P112_708
set_property         -dict {PACKAGE_PIN BG11  IOSTANDARD LVDS15   DIFF_TERM_ADV TERM_100                    } [get_ports fpga_syncin_n[6] ]    ; ## FMC2_LA04_N          IO_L4N_N1P3_M2P117_708
set_property         -dict {PACKAGE_PIN BF11  IOSTANDARD LVDS15   DIFF_TERM_ADV TERM_100                    } [get_ports fpga_syncin_p[6] ]    ; ## FMC2_LA04_P          IO_L4P_N1P2_M2P116_708
set_property         -dict {PACKAGE_PIN BA13  IOSTANDARD LVDS15   DIFF_TERM_ADV TERM_100                    } [get_ports fpga_syncin_n[7] ]    ; ## FMC2_LA05_N          IO_L25N_N8P3_M2P159_708
set_property         -dict {PACKAGE_PIN AY14  IOSTANDARD LVDS15   DIFF_TERM_ADV TERM_100                    } [get_ports fpga_syncin_p[7] ]    ; ## FMC2_LA05_P          IO_L25P_N8P2_M2P158_708
set_property         -dict {PACKAGE_PIN BD22  IOSTANDARD LVDS15                                             } [get_ports fpga_syncout_n[0]]    ; ## FMC1_LA01_CC_N       IO_L9N_GC_XCC_N3P1_M2P19_706
set_property         -dict {PACKAGE_PIN BC23  IOSTANDARD LVDS15                                             } [get_ports fpga_syncout_p[0]]    ; ## FMC1_LA01_CC_P       IO_L9P_GC_XCC_N3P0_M2P18_706
set_property         -dict {PACKAGE_PIN BD20  IOSTANDARD LVDS15                                             } [get_ports fpga_syncout_n[1]]    ; ## FMC1_LA06_N          IO_L10N_N3P3_M2P21_706
set_property         -dict {PACKAGE_PIN BC20  IOSTANDARD LVDS15                                             } [get_ports fpga_syncout_p[1]]    ; ## FMC1_LA06_P          IO_L10P_N3P2_M2P20_706
set_property         -dict {PACKAGE_PIN BG16  IOSTANDARD LVDS15                                             } [get_ports fpga_syncout_n[2]]    ; ## FMC1_LA25_N          IO_L10N_N3P3_M2P75_707
set_property         -dict {PACKAGE_PIN BF16  IOSTANDARD LVDS15                                             } [get_ports fpga_syncout_p[2]]    ; ## FMC1_LA25_P          IO_L10P_N3P2_M2P74_707
set_property         -dict {PACKAGE_PIN BD18  IOSTANDARD LVDS15                                             } [get_ports fpga_syncout_n[3]]    ; ## FMC1_LA26_N          IO_L3N_XCC_N1P1_M2P61_707
set_property         -dict {PACKAGE_PIN BC18  IOSTANDARD LVDS15                                             } [get_ports fpga_syncout_p[3]]    ; ## FMC1_LA26_P          IO_L3P_XCC_N1P0_M2P60_707
set_property         -dict {PACKAGE_PIN AU11  IOSTANDARD LVDS15                                             } [get_ports fpga_syncout_n[4]]    ; ## FMC2_LA06_N          IO_L14N_N4P5_M2P137_708
set_property         -dict {PACKAGE_PIN AU12  IOSTANDARD LVDS15                                             } [get_ports fpga_syncout_p[4]]    ; ## FMC2_LA06_P          IO_L14P_N4P4_M2P136_708
set_property         -dict {PACKAGE_PIN BG14  IOSTANDARD LVDS15                                             } [get_ports fpga_syncout_n[5]]    ; ## FMC2_LA07_N          IO_L5N_N1P5_M2P119_708
set_property         -dict {PACKAGE_PIN BG15  IOSTANDARD LVDS15                                             } [get_ports fpga_syncout_p[5]]    ; ## FMC2_LA07_P          IO_L5P_N1P4_M2P118_708
set_property         -dict {PACKAGE_PIN AV14  IOSTANDARD LVDS15                                             } [get_ports fpga_syncout_n[6]]    ; ## FMC2_LA08_N          IO_L17N_N5P5_M2P143_708
set_property         -dict {PACKAGE_PIN AV15  IOSTANDARD LVDS15                                             } [get_ports fpga_syncout_p[6]]    ; ## FMC2_LA08_P          IO_L17P_N5P4_M2P142_708
set_property         -dict {PACKAGE_PIN BD14  IOSTANDARD LVDS15                                             } [get_ports fpga_syncout_n[7]]    ; ## FMC2_LA09_N          IO_L11N_N3P5_M2P131_708
set_property         -dict {PACKAGE_PIN BD15  IOSTANDARD LVDS15                                             } [get_ports fpga_syncout_p[7]]    ; ## FMC2_LA09_P          IO_L11P_N3P4_M2P130_708

set_property         -dict {PACKAGE_PIN AY22  IOSTANDARD LVCMOS15                                     } [get_ports gpio[0]          ]    ; ## FMC0_LA15_P         IO_L6P_T0U_N10_AD6P_66
set_property         -dict {PACKAGE_PIN AY23  IOSTANDARD LVCMOS15                                     } [get_ports gpio[1]          ]    ; ## FMC0_LA15_N         IO_L6N_T0U_N11_AD6N_66
set_property         -dict {PACKAGE_PIN BA17  IOSTANDARD LVCMOS15                                     } [get_ports gpio[2]          ]    ; ## FMC0_LA19_P         IO_L23P_T3U_N8_67
set_property         -dict {PACKAGE_PIN BA16  IOSTANDARD LVCMOS15                                     } [get_ports gpio[3]          ]    ; ## FMC0_LA19_N         IO_L23N_T3U_N9_67
set_property         -dict {PACKAGE_PIN BE21  IOSTANDARD LVCMOS15                                     } [get_ports gpio[4]          ]    ; ## FMC0_LA13_P         IO_L8P_T1L_N2_AD5P_66
set_property         -dict {PACKAGE_PIN BE20  IOSTANDARD LVCMOS15                                     } [get_ports gpio[5]          ]    ; ## FMC0_LA13_N         IO_L8N_T1L_N3_AD5N_66
set_property         -dict {PACKAGE_PIN AU24  IOSTANDARD LVCMOS15                                     } [get_ports gpio[6]          ]    ; ## FMC0_LA14_P         IO_L7P_T1L_N0_QBC_AD13P_66
set_property         -dict {PACKAGE_PIN AU23  IOSTANDARD LVCMOS15                                     } [get_ports gpio[7]          ]    ; ## FMC0_LA14_N         IO_L7N_T1L_N1_QBC_AD13N_66
set_property         -dict {PACKAGE_PIN BF21  IOSTANDARD LVCMOS15                                     } [get_ports gpio[8]          ]    ; ## FMC0_LA16_P         IO_L5P_T0U_N8_AD14P_66
set_property         -dict {PACKAGE_PIN BG20  IOSTANDARD LVCMOS15                                     } [get_ports gpio[9]          ]    ; ## FMC0_LA16_N         IO_L5N_T0U_N9_AD14N_66
set_property         -dict {PACKAGE_PIN BG18  IOSTANDARD LVCMOS15                                     } [get_ports gpio[10]         ]    ; ## FMC0_LA22_N         IO_L20N_T3L_N3_AD1N_67
set_property         -dict {PACKAGE_PIN BE22  IOSTANDARD LVCMOS15                                     } [get_ports hmc_gpio1        ]    ; ## FMC0_LA11_N         IO_L10N_T1U_N7_QBC_AD4N_66
set_property         -dict {PACKAGE_PIN BD25  IOSTANDARD LVCMOS15                                     } [get_ports hmc_sync         ]    ; ## FMC0_LA07_N         IO_L18N_T2U_N11_AD2N_66
set_property         -dict {PACKAGE_PIN BC22  IOSTANDARD LVCMOS15                                     } [get_ports irqb[0]          ]    ; ## FMC0_LA08_P         IO_L17P_T2U_N8_AD10P_66
set_property         -dict {PACKAGE_PIN BC21  IOSTANDARD LVCMOS15                                     } [get_ports irqb[1]          ]    ; ## FMC0_LA08_N         IO_L17N_T2U_N9_AD10N_66
set_property         -dict {PACKAGE_PIN BC25  IOSTANDARD LVCMOS15                                     } [get_ports rstb             ]    ; ## FMC0_LA07_P         IO_L18P_T2U_N10_AD2P_66
set_property         -dict {PACKAGE_PIN BG25  IOSTANDARD LVCMOS15                                     } [get_ports rxen[0]          ]    ; ## FMC0_LA10_P         IO_L15P_T2L_N4_AD11P_66
set_property         -dict {PACKAGE_PIN BG24  IOSTANDARD LVCMOS15                                     } [get_ports rxen[1]          ]    ; ## FMC0_LA10_N         IO_L15N_T2L_N5_AD11N_66
set_property         -dict {PACKAGE_PIN BF24  IOSTANDARD LVCMOS15                                     } [get_ports spi0_csb         ]    ; ## FMC0_LA05_P         IO_L20P_T3L_N2_AD1P_66
set_property         -dict {PACKAGE_PIN BG23  IOSTANDARD LVCMOS15                                     } [get_ports spi0_miso        ]    ; ## FMC0_LA05_N         IO_L20N_T3L_N3_AD1N_66
set_property         -dict {PACKAGE_PIN AU21  IOSTANDARD LVCMOS15                                     } [get_ports spi0_mosi        ]    ; ## FMC0_LA04_P         IO_L21P_T3L_N4_AD8P_66
set_property         -dict {PACKAGE_PIN AV21  IOSTANDARD LVCMOS15                                     } [get_ports spi0_sclk        ]    ; ## FMC0_LA04_N         IO_L21N_T3L_N5_AD8N_66
set_property         -dict {PACKAGE_PIN BG21  IOSTANDARD LVCMOS15                                     } [get_ports spi1_csb         ]    ; ## FMC0_LA12_P         IO_L9P_T1L_N4_AD12P_66
set_property         -dict {PACKAGE_PIN BF23  IOSTANDARD LVCMOS15                                     } [get_ports spi1_sclk        ]    ; ## FMC0_LA11_P         IO_L10P_T1U_N6_QBC_AD4P_66
set_property         -dict {PACKAGE_PIN BF22  IOSTANDARD LVCMOS15                                     } [get_ports spi1_sdio        ]    ; ## FMC0_LA12_N         IO_L9N_T1L_N5_AD12N_66
set_property         -dict {PACKAGE_PIN AW23  IOSTANDARD LVDS15   DIFF_TERM_ADV TERM_100              } [get_ports sysref2_n        ]    ; ## FMC0_CLK0_M2C_N     IO_L12N_T1U_N11_GC_66
set_property         -dict {PACKAGE_PIN AV23  IOSTANDARD LVDS15   DIFF_TERM_ADV TERM_100              } [get_ports sysref2_p        ]    ; ## FMC0_CLK0_M2C_P     IO_L12P_T1U_N10_GC_66
set_property         -dict {PACKAGE_PIN BE25  IOSTANDARD LVCMOS15                                     } [get_ports txen[0]          ]    ; ## FMC0_LA09_P         IO_L24P_T3U_N10_66
set_property         -dict {PACKAGE_PIN BE24  IOSTANDARD LVCMOS15                                     } [get_ports txen[1]          ]    ; ## FMC0_LA09_N         IO_L24N_T3U_N11_66

