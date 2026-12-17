# AURORA-EYESCAN/ZCU102 HDL Project

Two 1-lane Aurora 64B66B links on GTH quad 230: link A on SFP0, link B on
SFP1, with the reference clock from the 156.25 MHz Si570 (U56). Connect SFP0
to SFP1 with an SFP+ direct-attach cable to run the links in loopback.

## Building the project

The parameter configurable through the `make` command is:

- LANE_RATE: Aurora lane rate in Gbps: 6.25, 10.3125 or 12.5

```
cd projects/aurora_eyescan/zcu102
make
```

### Example configurations

#### Lane rate 10.3125 Gbps (default)

```
make LANE_RATE=10.3125
```

#### Lane rate 6.25 Gbps

```
make LANE_RATE=6.25
```

#### Lane rate 12.5 Gbps

```
make LANE_RATE=12.5
```

The Linux device tree sets the Si570 to 156.25 MHz:
`zynqmp-zcu102-rev10-aurora-eyescan.dts`.
