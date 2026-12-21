<!-- no_build_example, no_no_os -->

# AD4134-FMC/ZED HDL Project

- VADJ with which it was tested in hardware: 1.8V

## Building the project

```
cd projects/ad4134_fmc/zed
make                  # DAISY_CHAIN=0, quad-channel parallel (default)
make DAISY_CHAIN=1    # single-channel format, all 4 channels on DOUT0
```

### Build options

| Parameter     | Value         | Data interface           | SPI Engine SDI | DMA src/dest | ODR period | ODR         |
|---------------|---------------|--------------------------|----------------|--------------|------------|-------------|
| `DAISY_CHAIN` | `0` (default) | quad-channel, 4 DOUT     | 4              | 128 / 64 bit | 85         | ~1.18 MSPS  |
| `DAISY_CHAIN` | `1`           | single-channel, DOUT0    | 1              | 32 / 64 bit  | 600        | ~166.7 kSPS |

The selected mode is stored in the system ID string (`DAISY_CHAIN=0/1`).

With `DAISY_CHAIN=1` all 4 channels (4 x 32 bit) go out on DOUT0 per ODR, so the ODR period is
raised to keep the transfer within the DCLK rate. The ADC must be configured for the
single-channel data format in software (register 0x12 `DIGITAL_INTERFACE_CONFIG`).

Corresponding device tree: [zynq-zed-adv7511-ad4134.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm/boot/dts/xilinx/zynq-zed-adv7511-ad4134.dts)
