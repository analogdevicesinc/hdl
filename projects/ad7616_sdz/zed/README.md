<!-- no_dts -->

# AD7616-SDZ/ZED HDL Project

Corresponding No-OS project for both configurations: [ad7616-sdz](https://github.com/analogdevicesinc/no-OS/tree/main/projects/ad7616-sdz)

- VADJ with which it was tested in hardware: 3.3V

## Building the project

The parameter configurable through the `make` command, can be found below, as well as in the **system_project.tcl** file; it contains the default configuration.

```
cd projects/ad7616_sdz/zed
make
```

Depending on the required interface mode, some hardware modifications need to be done.
  - SL5 - unmounted - Parallel interface
  - SL5 - mounted - Serial interface
Note: This switch is a hardware switch. Please rebuild the design if the variable has been changed.

### Overridable parameters

| Key | Default | Values and description |
| --- | --- | --- |
| INTF | 0 | Interface: `0` = parallel, `1` = serial |
| NUM_OF_SDIO | 2 | Number of SDI lines (serial interface only): `1`, `2` |

### Example configurations

#### [DEFAULT] Parallel interface

This specific command is equivalent to running `make` only:

```
make INTF=0
```

#### Serial interface, 1 SDI line

```
make INTF=1 NUM_OF_SDIO=1
```

#### Serial interface, 2 SDI lines

```
make INTF=1
```
