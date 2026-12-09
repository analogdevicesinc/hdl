<!-- no_no_os -->

# AD9166-FMC-EBZ/ZCU102 HDL Project

## Building the project

The parameters configurable through the `make` command, can be found below.

```
cd projects/ad9166_ebz/zcu102
make
```

All of the TX link modes can be found in the
[AD9166 data sheet](https://www.analog.com/media/en/technical-documentation/data-sheets/AD9166.pdf).
We offer support for only a few of them.

If other configurations are desired, then the parameters from the HDL project (see below) need to be changed, as well as the Linux project configurations.

The overwritable parameters from the environment are:

- ADI_DAC_MODE - predefined configuration of JESD M, L, S, F, HD, N, NP parameters based on the no. of lanes (check **common/config.tcl**);
- M - number of converters per link
- L - number of lanes per link
- S - number of samples per converter per frame
- NP - number of bits per sample, only 16 is supported

### Example configurations

#### AD9166, TX mode 08 (default)

This specific command is equivalent to running `make` only:

```
make ADI_DAC_MODE=08
```

For this mode Lane rate = 12.5 Gbps. The lane rate is fixed: the transceiver
settings and the 312.5 MHz reference clock (lane rate/40) constraint support
only 12.5 Gbps.
