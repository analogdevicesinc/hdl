<!-- no_dts -->

# AD738X-FMC/LFCPNX HDL Project

Corresponding No-OS project: [ad738x_fmcz](https://github.com/analogdevicesinc/no-OS/tree/main/projects/ad738x_fmcz)

## Requirements

Download the necessary Lattice Propel Builder IPs by running the following commands in the Lattice Propel Builder TCL Console:

```
ip_catalog_install -vlnv latticesemi.com:ip:gpio:1.8.0
ip_catalog_install -vlnv latticesemi.com:ip:spi_controller:2.4.0
ip_catalog_install -vlnv latticesemi.com:ip:i2c_controller:2.4.0
ip_catalog_install -vlnv latticesemi.com:ip:axi_interconnect:2.2.1
ip_catalog_install -vlnv latticesemi.com:ip:uart:1.5.0
ip_catalog_install -vlnv latticesemi.com:module:apb_interconnect:1.4.0
ip_catalog_install -vlnv latticesemi.com:ip:axi2apb_bridge:1.4.0
```

## Building the project

The parameters configurable through the `make` command, can be found below, as
well as in the **system_project_pb.tcl** file which contains the default configurations.

```
cd projects/ad738x_fmc/lfcpnx
make
```

### Overridable parameters

| Key | Default | Values and description |
| --- | --- | --- |
| ALERT_SPI_N | 0 | `1` = sdi[1] and sdi[3] connected to GPIO inputs, leaving a single SDI line (sdi[0]); `0` = all SDI lines used for data |
| NUM_OF_SDIO | 1 | Number of SDI lines: `1`, `2`, `4` (if ALERT_SPI_N=0) |
| DATA_WIDTH | 16 | Word length [bits] of the SDO simulation model used in the simulation project |
| SYSMEM_INIT_FILE | (empty) | Path to a system memory initialization file (`<path_to>/<sysmem_file>.mem`), to build the project with an already initialized system memory; otherwise it can be loaded using the OCM debugger from Lattice Propel SDK |

### Example configurations

#### [DEFAULT] Default configuration

This specific command is equivalent to running `make` only:

```
make ALERT_SPI_N=0 NUM_OF_SDIO=1 DATA_WIDTH=16
```

#### Default configuration with SYSMEM_INIT_FILE

```
make SYSMEM_INIT_FILE=<path_to>/<sysmem_file>.mem
```

#### Building block design only for simulation with SYSMEM_INIT_FILE

```
make pb SYSMEM_INIT_FILE=<path_to>/<sysmem_file>.mem
```

When the Propel Builder finishes generating the block design you can open the
project, switch to simulation project, generate the Questasim simulation project
and start the simulation.

NOTE:

The Software support is still work in progress and can be found here: https://github.com/analogdevicesinc/no-OS/tree/main/projects/ad738x_fmcz
