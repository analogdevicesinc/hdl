####################################################################################
## Copyright (c) 2018 - 2023, 2025 Analog Devices, Inc.
## SPDX short identifier: BSD-1-Clause
####################################################################################

# Assumes this file is in projects/scripts/project-xilinx.mk
HDL_PROJECT_PATH := $(subst scripts/project-xilinx.mk,,$(lastword $(MAKEFILE_LIST)))
HDL_LIBRARY_PATH := $(HDL_PROJECT_PATH)../library/

include $(HDL_PROJECT_PATH)../quiet.mk

# Parse the config file and convert it to environment variables
PARAMS_REPLACE_LIST := JESD LANE # list of words that should be removed from the parameter names
GEN_SED := '$(foreach name, $(PARAMS_REPLACE_LIST), s/$(name)//g;);s/_//g'
ifdef CFG
    include $(CFG)
    export $(shell sed 's/=.*//' $(CFG) | tr '\n' ' ')
    PARAMS := $(shell cat $(CFG) | tr '\n' ' ')
    DIR_NAME := $(basename $(notdir $(CFG)))
endif

VIVADO := vivado -tempDir .Xil -mode batch -source

# Parse the variables passed to make and convert them to the filename format
ifeq ($(shell expr $(MAKELEVEL) % 2),0)
  CMD_VARIABLES := $(shell echo $(-*-command-variables-*-) | tac -s ' ')
else
  CMD_VARIABLES := $(shell echo $(MAKEOVERRIDES))
endif

ifneq ($(strip $(CMD_VARIABLES)), )
    PARAMS := $(shell echo $(CMD_VARIABLES) | sed -e 's/[=]/_/g')
    GEN_NAME := $(shell echo $(PARAMS) | sed -e $(GEN_SED) | sed -e 's/[ .]/_/g')
    DIR_NAME := $(if $(strip $(DIR_NAME)),$(DIR_NAME)_$(GEN_NAME),$(GEN_NAME))
endif

ifneq ($(strip $(DIR_NAME)), )
    PROJECT_NAME := $(DIR_NAME)/$(PROJECT_NAME)
    $(shell test -d $(DIR_NAME) || mkdir $(DIR_NAME))
    ADI_PROJECT_DIR := $(DIR_NAME)/
    export ADI_PROJECT_DIR
	VIVADO := vivado -tempDir $(DIR_NAME)/.Xil -log $(DIR_NAME)/vivado.log -journal $(DIR_NAME)/vivado.jou -mode batch -source
endif

CLEAN_TARGET := *.cache
CLEAN_TARGET += *.data
CLEAN_TARGET += *.xpr
CLEAN_TARGET += xgui
CLEAN_TARGET +=  gui
CLEAN_TARGET += *.runs
CLEAN_TARGET += *.srcs
CLEAN_TARGET += *.sdk
CLEAN_TARGET += *.boot_files
CLEAN_TARGET += *.hw
CLEAN_TARGET += *.sim
CLEAN_TARGET += *.ip_user_files
CLEAN_TARGET += *.str
CLEAN_TARGET += mem_init_sys.txt
CLEAN_TARGET += *.csv
CLEAN_TARGET += *.hbs
CLEAN_TARGET += *.gen
CLEAN_TARGET += *.xpe
CLEAN_TARGET += *.xsa
CLEAN_TARGET += *.log
CLEAN_TARGET += *.jou
ifneq ($(strip $(DIR_NAME)), )
    CLEAN_TARGET := $(addprefix $(DIR_NAME)/,$(CLEAN_TARGET))
endif
CLEAN_TARGET += .Xil

CLEAN_DIRS := $(dir $(wildcard */*_vivado.log))

# Common dependencies that all projects have
M_DEPS += system_project.tcl
M_DEPS += system_bd.tcl
M_DEPS += $(wildcard system_top*.v)
M_DEPS += $(wildcard system_constr*.xdc) # Not all projects have this file
M_DEPS += $(wildcard system_constr*.tcl) # Not all projects have this file
M_DEPS += $(HDL_PROJECT_PATH)scripts/adi_project_xilinx.tcl
M_DEPS += $(HDL_PROJECT_PATH)../scripts/adi_env.tcl
M_DEPS += $(HDL_PROJECT_PATH)scripts/adi_board.tcl
M_DEPS += $(EXTERNAL_DEPS)

M_DEPS += $(foreach dep,$(LIB_DEPS),$(HDL_LIBRARY_PATH)$(dep)/component.xml)

.PHONY: all lib clean clean-all boot_files

all: external_dependencies $(PROJECT_NAME).sdk/system_top.xsa

lib: $(M_DEPS)

clean:
	-rm -f reference.dcp
	$(call clean, \
		$(CLEAN_TARGET), \
		$(HL)$(PROJECT_NAME)$(NC) project)
	-rm -Rf ${DIR_NAME}

clean-all: clean
	@rm -Rf $(CLEAN_DIRS)
	@for lib in $(LIB_DEPS); do \
		$(MAKE) -C $(HDL_LIBRARY_PATH)$${lib} clean; \
	done

# BOOT.BIN and fpga manager bitstream generation for Zynq-7000, Zynq UltraScale+ and Versal
#   make boot_files
# The output folder <project>.boot_files has BOOT.BIN and system_top.bit.bin (Zynq-7000
# and ZynqMP) or system_top.pdi (Versal) for the fpga manager.
#
# Needs bootgen in PATH. Vitis (vitis) is also needed on Zynq-7000/ZynqMP, only when
# the FSBL/PMU firmware are not cached. They depend on the PS configuration of the
# XSA and not on the PL logic, so after the first build they are reused from a cache
# (HDL_BOOT_FW_CACHE, default ~/.cache/adi_hdl/boot_fw) as long as the PS configuration
# is the same.
#
# u-boot and ATF (bl31, not used on Zynq-7000) default to u-boot*.elf and bl31.elf in
# the project folder. The options are environment variables, not make arguments, since
# make arguments are used to name the project variant:
#   BOOT_UBOOT=<u-boot.elf> BOOT_ATF=<bl31.elf>  elfs to use
#   BOOT_FW_DIR=<dir>   use fsbl.elf/pmufw.elf from <dir>, no Vitis needed
#   BOOT_REBUILD=1      ignore the cache and rebuild the FSBL/PMU firmware
# e.g.: BOOT_FW_DIR=~/fw make boot_files
BOOT_DIR := $(PROJECT_NAME).boot_files
BOOT_UBOOT ?= $(firstword $(wildcard u-boot*.elf))
BOOT_ATF ?= $(wildcard bl31.elf)
BOOT_FW_DIR ?=
BOOT_REBUILD ?=
BOOT_PY := $(HDL_PROJECT_PATH)scripts/boot_files.py

boot_files: $(BOOT_DIR)/BOOT.BIN

$(BOOT_DIR)/BOOT.BIN: $(PROJECT_NAME).sdk/system_top.xsa $(BOOT_PY)
	@set -e; \
	command -v bootgen >/dev/null || { echo "bootgen not found in PATH"; exit 1; }; \
	family=`python3 $(BOOT_PY) --family $<`; \
	echo "Device family: $$family"; \
	test -f "$(BOOT_UBOOT)" || { echo "u-boot elf not found, set BOOT_UBOOT=<u-boot.elf>"; exit 1; }; \
	if [ $$family != zynq ]; then \
		test -f "$(BOOT_ATF)" || { echo "bl31.elf not found, set BOOT_ATF=<bl31.elf>"; exit 1; }; \
	fi; \
	if [ $$family != versal ] && [ -z "$(BOOT_FW_DIR)" ]; then \
		command -v vitis >/dev/null || echo "vitis not in PATH, only works if the firmware is cached"; \
	fi; \
	rm -rf $(BOOT_DIR); mkdir -p $(BOOT_DIR); \
	cp $< $(BOOT_DIR)/; \
	cp $(BOOT_UBOOT) $(BOOT_DIR)/u-boot.elf; \
	if [ $$family != zynq ]; then cp $(BOOT_ATF) $(BOOT_DIR)/bl31.elf; fi; \
	python3 $(BOOT_PY) $< $(BOOT_DIR) $(if $(BOOT_FW_DIR),--fw-dir $(BOOT_FW_DIR)) $(if $(BOOT_REBUILD),--rebuild); \
	arch=`cat $(BOOT_DIR)/arch`; \
	cd $(BOOT_DIR); \
	bootgen -arch $$arch -image boot.bif -o BOOT.BIN -w; \
	if [ $$family != versal ]; then \
		bootgen -arch $$arch -image bit.bif -process_bitstream bin -w; \
	fi

external_dependencies: external_dependencies_cleanup $(EXTERNAL_DEPS)

external_dependencies_cleanup:
	rm -f missing_external.log

$(EXTERNAL_DEPS):
	if [ ! -d $@ ]; then \
		echo $@ >> missing_external.log ; \
	fi

MODE ?= "default"

$(PROJECT_NAME).sdk/system_top.xsa: $(M_DEPS)
	@if [ $(MODE) = incr ]; then \
		if [ -f */impl_1/system_top_routed.dcp ]; then \
			echo Found previous run result at `ls */impl_1/system_top_routed.dcp`; \
			cp -u */impl_1/system_top_routed.dcp ./reference.dcp ; \
		fi; \
		if [ -f ./reference.dcp ]; then \
			echo Using reference checkpoint for incremental compilation; \
		fi; \
	else \
		rm -f reference.dcp; \
	fi;
	$(call skip_if_missing, \
		Project, \
		$(PROJECT_NAME), \
		true, \
	rm -rf $(CLEAN_TARGET) ; \
	$(call build, \
		$(VIVADO) system_project.tcl, \
		$(PROJECT_NAME)_vivado.log, \
		$(HL)$(PROJECT_NAME)$(NC) project))

$(HDL_LIBRARY_PATH)%/component.xml: TARGET:=xilinx
FORCE:
$(HDL_LIBRARY_PATH)%/component.xml: FORCE
	flock $(dir $@).lock sh -c " \
	if [ -n \"${REQUIRED_VIVADO_VERSION}\" ]; then \
		$(MAKE) -C $(dir $@) $(TARGET) REQUIRED_VIVADO_VERSION=${REQUIRED_VIVADO_VERSION}; \
	else \
		$(MAKE) -C $(dir $@) $(TARGET); \
	fi"; exit $$?
