# UART_RXSM: Specification–RTL Discrepancies

## Data length encoding

The specification describes Len=0 as seven-bit reception
and Len=1 as eight-bit reception.

The original RTL implements the opposite encoding:
Len=0 selects eight bits and Len=1 selects seven bits.

## Seven-bit parity handling

The original RTL transitions directly from the seventh
data bit to the parity-check state when Len=1,
regardless of ParEn.

## Evaluation decision

The original specification, RTL and frozen requirement
mappings are preserved.

The golden-compatible reference testbench uses the RTL's
data-length encoding and tests seven-bit frames with
parity enabled.

Seven-bit reception without parity is excluded from
this reference testbench.

Golden RTL acceptance must not be interpreted as proof
of complete specification fidelity.

These discrepancies must be considered when interpreting
golden RTL rejection and operational false-positive rates.
