### Requirement Group `[REQ_CMD_DECODE]`
Requirement: The module decodes SDRAM commands from the combination of chip select, row address strobe,
column address strobe, and write enable signals. Each command (activate, auto-refresh,
burst terminate, load mode register, precharge, read, write) is recognized when the
corresponding control signal combination is asserted. This requirement verifies that
command decoding produces the correct internal command enables for each valid command.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
vvp: vvp_net_sig.cc:685: virtual void vvp_fun_signal_string_aa::vec4_value(vvp_vector4_t&) const: Assertion `0' failed.
