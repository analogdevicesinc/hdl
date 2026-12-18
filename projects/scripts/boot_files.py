####################################################################################
## Copyright (c) 2026 Analog Devices, Inc.
## SPDX short identifier: BSD-1-Clause
####################################################################################
#
# Collect the files needed to build BOOT.BIN and the fpga manager bitstream from a
# Xilinx SoC XSA: Zynq-7000, Zynq UltraScale+ and Versal.
# Replaces the xsct based flow, which is removed in Vitis 2026.1.
#
#   python3 boot_files.py <system_top.xsa> <output dir> [--fw-dir <dir>] [--rebuild]
#   python3 boot_files.py --family <system_top.xsa>
#
# Writes to <output dir>: fsbl.elf (+ pmufw.elf on ZynqMP), system_top.bit (system_top.pdi
# on Versal), arch (bootgen architecture), boot.bif (BOOT.BIN, expects u-boot.elf and,
# on ZynqMP and Versal, bl31.elf in the same folder), bit.bif (fpga manager .bit.bin).
#
# The FSBL and PMU firmware only depend on the PS configuration, not on the PL logic.
# They are built with Vitis only when needed and then cached by a hash of the PS
# configuration files in the XSA (cache folder: $HDL_BOOT_FW_CACHE or
# ~/.cache/adi_hdl/boot_fw). Prebuilt ELFs can be given with --fw-dir.
# Versal does not need Vitis, the PDI of the XSA already contains the PLM and PSMFW.

import hashlib
import os
import re
import shutil
import subprocess
import sys
import zipfile

PLATFORM = "hw0"

# family: (bootgen arch, cpu for fsbl, member with the PS configuration, firmware elfs)
FAMILIES = {
    "zynq": ("zynq", "ps7_cortexa9_0", "ps7_init.c", ["fsbl.elf"]),
    "zynqmp": ("zynqmp", "psu_cortexa53_0", "psu_init.c", ["fsbl.elf", "pmufw.elf"]),
    "versal": ("versal", None, None, []),
}


def family_of(xsa):
    with zipfile.ZipFile(xsa) as z:
        text = z.read("sysdef.xml").decode(errors="ignore")
    part = re.search(r'"(xc[a-z0-9]+)(-[a-z0-9-]+)?"', text, re.I)
    if part is None:
        sys.exit("cannot find the device part in " + xsa)
    name = part.group(1).lower()
    if name.startswith("xc7z"):
        return "zynq"
    if name.startswith("xczu"):
        return "zynqmp"
    if re.match(r"xcv[cemhp]", name):
        return "versal"
    sys.exit("%s (%s) is not a Zynq or Versal device" % (xsa, name))


def cache_key(xsa, family):
    h = hashlib.sha256()
    h.update(family.encode())
    h.update(os.path.basename(os.environ.get("XILINX_VITIS", "unknown")).encode())
    with open(__file__, "rb") as f:
        h.update(f.read())
    with zipfile.ZipFile(xsa) as z:
        h.update(z.read(FAMILIES[family][2]))
    return h.hexdigest()[:16]


def build_fw(xsa, family, dest):
    """Runs under 'vitis -s': build the FSBL (and PMU firmware) in a temporary workspace."""
    import vitis

    ws = os.path.join(dest, "vitis_ws")
    shutil.rmtree(ws, ignore_errors=True)
    os.makedirs(ws)
    client = vitis.create_client()
    client.set_workspace(path=ws)
    plat = client.create_platform_component(
        name=PLATFORM, hw_design=xsa, os="standalone",
        cpu=FAMILIES[family][1], generate_dtb=False)
    if family == "zynqmp":
        # domain required by the PMU firmware application
        plat.add_domain(cpu="psu_pmu_0", os="standalone", name="zynqmp_pmufw",
                        display_name="zynqmp_pmufw")
    plat.build()
    export = os.path.join(ws, PLATFORM, "export", PLATFORM)
    shutil.copy(os.path.join(export, "sw", "boot", "fsbl.elf"), dest)
    if family == "zynqmp":
        app = client.create_app_component(
            name="pmufw", platform=os.path.join(export, PLATFORM + ".xpfm"),
            domain="zynqmp_pmufw", template="zynqmp_pmufw")
        app.build()
        shutil.copy(os.path.join(ws, "pmufw", "build", "pmufw.elf"), dest)
    vitis.dispose()
    shutil.rmtree(ws, ignore_errors=True)


def get_fw(xsa, family, fw_dir, rebuild):
    names = FAMILIES[family][3]
    if fw_dir:
        return fw_dir
    cache = os.environ.get("HDL_BOOT_FW_CACHE",
                           os.path.expanduser("~/.cache/adi_hdl/boot_fw"))
    cache = os.path.join(cache, "%s-%s" % (family, cache_key(xsa, family)))
    if not rebuild and all(os.path.isfile(os.path.join(cache, n)) for n in names):
        print("Reusing cached %s from %s" % (", ".join(names), cache))
        return cache
    print("Building %s with Vitis (cached in %s)" % (", ".join(names), cache))
    shutil.rmtree(cache, ignore_errors=True)
    os.makedirs(cache)
    subprocess.check_call(["vitis", "-s", os.path.abspath(__file__),
                           "--build", xsa, family, cache])
    return cache


def extract(xsa, suffix, dest, name):
    with zipfile.ZipFile(xsa) as z:
        members = [m for m in z.namelist() if m.endswith(suffix)]
        if not members:
            sys.exit("no %s file in %s" % (suffix, xsa))
        with z.open(members[0]) as src, open(os.path.join(dest, name), "wb") as dst:
            shutil.copyfileobj(src, dst)


def write(path, text):
    with open(path, "w") as f:
        f.write(text)


def main():
    argv = sys.argv[1:]
    if argv[:1] == ["--build"]:
        build_fw(os.path.abspath(argv[1]), argv[2], argv[3])
        return
    if argv[:1] == ["--family"] and len(argv) == 2:
        print(family_of(argv[1]))
        return
    rebuild = "--rebuild" in argv
    fw_dir = None
    if "--fw-dir" in argv:
        i = argv.index("--fw-dir")
        fw_dir = os.path.abspath(argv[i + 1])
        del argv[i:i + 2]
    argv = [a for a in argv if a != "--rebuild"]
    if len(argv) != 2:
        sys.exit(__doc__)
    xsa, out = os.path.abspath(argv[0]), os.path.abspath(argv[1])
    os.makedirs(out, exist_ok=True)

    family = family_of(xsa)
    arch = FAMILIES[family][0]
    write(os.path.join(out, "arch"), arch + "\n")

    if family == "versal":
        extract(xsa, ".pdi", out, "system_top.pdi")
        write(os.path.join(out, "boot.bif"),
              "all:\n{\n"
              " image\n {\n  { type=bootimage, file=system_top.pdi }\n }\n"
              " image\n {\n  id = 0x1c000000, name=apu_subsystem\n"
              "  { core=a72-0, exception_level=el-3, trustzone, file=bl31.elf }\n"
              "  { core=a72-0, exception_level=el-2, file=u-boot.elf }\n }\n}\n")
        return

    fw = get_fw(xsa, family, fw_dir, rebuild)
    for name in FAMILIES[family][3]:
        shutil.copy(os.path.join(fw, name), out)
    extract(xsa, ".bit", out, "system_top.bit")

    if family == "zynqmp":
        boot = ("the_ROM_image:\n{\n"
                "[bootloader,destination_cpu=a53-0] fsbl.elf\n"
                "[pmufw_image] pmufw.elf\n"
                "[destination_device=pl] system_top.bit\n"
                "[destination_cpu=a53-0,exception_level=el-3,trustzone] bl31.elf\n"
                "[destination_cpu=a53-0,exception_level=el-2] u-boot.elf\n}\n")
    else:
        boot = ("the_ROM_image:\n{\n[bootloader] fsbl.elf\nsystem_top.bit\nu-boot.elf\n}\n")
    write(os.path.join(out, "boot.bif"), boot)
    # bitstream for the fpga manager (system_top.bit.bin)
    write(os.path.join(out, "bit.bif"), "all:\n{\n system_top.bit\n}\n")


main()
