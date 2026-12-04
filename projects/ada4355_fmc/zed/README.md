<!-- no_dts, no_no_os -->

# ADA4355-FMC/ZED HDL Project

- VADJ with which it was tested in hardware: 2.5V

## Building the project

The parameters configurable through the `make` command, can be found below, as well as in the **system_project.tcl** file; it contains the default
configuration.

```
cd projects/ada4355_fmc/zed
make
```

This project supports two pinout variants, which are differentiated by how the frame clock signals are distributed.

For ADA4355 the XDC constraints are not optimized for ISERDES, as the frame clock signals are located in a different I/O bank from the other related signals. To address this, a BUFMRCE buffer is used to distribute the frame clock to all ISERDES instances.

### Overridable parameters

| Key | Default | Values and description |
| --- | --- | --- |
| BUFMRCE_EN | 0 | Evaluation board type: `0` = ADA4356 (pinout with optimized constraints), `1` = ADA4355 (pinout with non-optimized constraints, BUFMRCE used) |
| TDD_EN | 0 | TDD controller for LiDAR timing control (only with BUFMRCE_EN=0): `0` = disabled, `1` = adds axi_tdd with laser trigger and DMA synchronization |

### Example configurations

#### [DEFAULT] ADA4356 - plain ADC capture

This specific command is equivalent to running `make` only:

```
make BUFMRCE_EN=0 TDD_EN=0
```

#### ADA4356 - with TDD for LiDAR

```
make BUFMRCE_EN=0 TDD_EN=1
```

#### ADA4355 - plain ADC capture

```
make BUFMRCE_EN=1 TDD_EN=0
```
