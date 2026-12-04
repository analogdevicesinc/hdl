<!-- no_dts, no_no_os -->

# AD469X-EVB/DE10NANO HDL Project

- VIO with which it was tested in hardware: 3.3V

## Building the project

The parameter configurable through the `make` command, can be found below, as well as in the **system_project.tcl** file; it contains the default configuration.

```
cd projects/ad469x_evb/de10nano
make
```

### Overridable parameters

| Key | Default | Values and description |
| --- | --- | --- |
| SPI_4WIRE | 0 | CNV signal connection: `0` = linked to PWM, `1` = linked to SPI_CS |

### Example configurations

#### [DEFAULT] Default configuration

This specific command is equivalent to running `make` only:

```
cd projects/ad469x_evb/de10nano
make SPI_4WIRE=0
```
