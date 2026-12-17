# AURORA-EYESCAN/VPK180 HDL Project

One 4-lane Aurora 64B66B link on GTM quad 111 (QSFPDD3), with the reference
clock from the 156.25 MHz RC21008A. Insert a QSFP-DD loopback module in
QSFPDD3 to run the link in loopback.

The GTM has no eye scan reachable from the fabric. The bit error rate comes
from the PRBS checker of each GTM channel, controlled by axi_aurora_status
and read through the quad registers.

## Building the project

The parameters configurable through the `make` command are:

- LANE_RATE: Aurora lane rate in Gbps: 10.3125, 12.5 or 25.78125
- QSFPDD_SIDEBAND: 1 adds the QSFPDD3 ResetL, InitMode, ModPrsL and IntL
  pins (PL bank 711) on the PS GPIO EMIO. Their package pins must be set in
  system_constr_qsfpdd_sideband.xdc first. Default 0.

```
cd projects/aurora_eyescan/vpk180
make
```

### Example configurations

#### Lane rate 10.3125 Gbps (default)

```
make LANE_RATE=10.3125
```

#### Lane rate 12.5 Gbps

```
make LANE_RATE=12.5
```

#### Lane rate 25.78125 Gbps

```
make LANE_RATE=25.78125
```
