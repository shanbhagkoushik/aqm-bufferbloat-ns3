# =============================================================================
# wscript for AQM Bufferbloat Simulation
# Place this in ns-3-dev/ (root of ns-3 source tree)
# Or add the simulation to an existing module's wscript
# =============================================================================

def build(bld):
    # This assumes the simulation file is in the ns-3 root directory
    # If you put it in src/applications/examples/, adjust the path accordingly

    # Build the simulation program
    bld.program(
        target='aqm-bufferbloat-simulation',
        source='aqm-bufferbloat-simulation.cc',
        use=[
            'core',
            'network',
            'internet',
            'point-to-point',
            'applications',
            'traffic-control',
            'flow-monitor',
            'netanim',
        ],
        includes='.',
    )

    # If you want to install it to examples:
    # bld.install_files('${EXAMPLESDIR}/aqm-bufferbloat', 'aqm-bufferbloat-simulation.cc')