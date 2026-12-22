##############################################################################
## Copyright (C) 2014-2024, 2026 Analog Devices, Inc. All rights reserved.
### SPDX short identifier: BSD-1-Clause
##############################################################################

export NAME=`basename $0`

if [[ -z ${MODE+x} ]]; then
	MODE="batch"
	echo "INFO: MODE environment variable is not set. Defaulting to batch simulation mode."
else
	case "$MODE" in
		batch|gui)
			;;
		*)
			echo "ERROR: Invalid mode option."
			echo "Please export or re-export the MODE environment variable."
			echo "Valid mode options:"
			echo "* batch - Command line"
			echo "* gui - Graphical User Interface"
			exit 1
			;;
	esac
fi
MODE="-"${MODE}

case "$SIMULATOR" in
	modelsim|questasim)
  	# ModelSim / QuestaSim flow
  	vlib work
  	vlog ${SOURCE} || exit 1
		vsim ${NAME} -do "add log /* -r; run -a" $MODE -logfile ${NAME}_${SIMULATOR}.log || exit 1
		;;

	xsim)
		# XSim flow
		# XVLOG_OPTS and XELAB_OPTS are optional and empty by default. A test
		# bench that needs vendor primitive libraries or parameter overrides sets
		# them before sourcing this script, for example
		# XELAB_OPTS="-L unisims_ver glbl -generic_top NUM_LANES=2"
		xvlog -sv -log ${NAME}_xvlog.log --sourcelibdir . ${XVLOG_OPTS} ${SOURCE} || exit 1
		xelab -log ${NAME}_xelab.log -debug all ${NAME} ${XELAB_OPTS} || exit 1
		if [[ "$MODE" == "-gui" ]]; then
			echo "log_wave -r *" > xsim_gui_cmd.tcl
			echo "run all" >> xsim_gui_cmd.tcl
			xsim ${XSIM_SNAPSHOT:-work.${NAME}} -gui -tclbatch xsim_gui_cmd.tcl -log ${NAME}_${SIMULATOR}.log
		else
			xsim ${XSIM_SNAPSHOT:-work.${NAME}} -R -log ${NAME}_${SIMULATOR}.log
		fi
		;;

	xcelium)
		# Xcelium flow
		xmvlog -NOWARN NONPRT ${SOURCE} || exit 1
		xmelab -access +rc ${NAME}
		if [[ "$MODE" == "-gui" ]]; then
			xmsim ${NAME} -gui || exit 1
		else
			xmsim ${NAME} || exit 1
		fi
		;;

	icarus)
		#Icarus flow
		iverilog -g2005-sv -o run_${NAME} -I.. ${SOURCE} > ${NAME}_${SIMULATOR}.log 2>&1 || exit 1
		./run_${NAME} > ${NAME}_${SIMULATOR}.log
		cat ${NAME}_${SIMULATOR}.log
		;;

	*)
		echo "ERROR: Invalid simulator option."
		echo "Please export or re-export the SIMULATOR environment variable."
		echo "Valid simulator options:"
		echo "* modelsim / questasim -> Mentor / Siemens"
		echo "* xsim -> Vivado"
		echo "* xcelium -> Cadence"
		echo "* icarus -> Icarus Verilog"
		exit 1
		;;
esac
