# AURORA-EYESCAN HDL Project

- HDL project documentation: https://developer.analog.com/docs/hdl/projects/aurora_eyescan/

AMD Aurora 64B66B links on the evaluation board transceivers, with the
transceiver eye scan, PRBS and loopback of axi_adxcvr (through
util_adxcvr_aurora), the link status and error counters of axi_aurora_status
and a PRBS-31 payload test (aurora_prbs_gen_check).

## Supported parts

| Part name | Description                                                      |
|-----------|------------------------------------------------------------------|
| ZCU102    | Zynq UltraScale+ MPSoC board, two 1-lane links on SFP0 and SFP1  |
| VPK180    | Versal Premium board, one 4-lane GTM link on QSFPDD3             |

## Building the project

Please enter the folder for the FPGA carrier you want to use and read the README.md.
