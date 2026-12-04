<!-- no_dts, no_no_os -->

# AD4062-ARDZ/DE10NANO HDL Project

- VIO with which it was tested in hardware: 3.3V

## Building the project

The parameter configurable through the `make` command, can be found below, as well as in the **system_project.tcl** file; it contains the default configuration.

```
cd projects/ad4062_ardz/de10nano
make
```

### Overridable parameters

| Key | Default | Values and description |
| --- | --- | --- |
| OFFLOAD | 0 | Offload mode, adds AXI_DMAC and AXI_PWM to the design: `0` = disabled, `1` = enabled |

### Example configurations

#### [DEFAULT] Offload mode disabled

This specific command is equivalent to running `make` only:

```
make OFFLOAD=0
```

#### Offload mode enabled

```
make OFFLOAD=1
```
