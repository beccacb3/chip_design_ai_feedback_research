# FixMe-30 Benchmark Design Audit (Spec–RTL Discrepancies & RTL Quirks)

This table summarizes every verified specification–RTL discrepancy, RTL bug, and structurally unreachable dead-code/coverpoint issue across all 30 designs in [`configs/designs/fixme30.yaml`](../configs/designs/fixme30.yaml).

> **Research Note**: Original `spec.md` and `golden/rtl/` files are preserved unmodified to maintain benchmark integrity. Discrepancies below directly explain why blind spec-faithful LLM testbenches can be falsely penalized on golden RTL acceptance—see also [`reference_validation/known_discrepancies/`](../reference_validation/known_discrepancies/).

## Summary
- **Total designs audited**: 30 (10 Level 1, 10 Level 2, 10 Level 3)
- **Designs with no known spec/RTL issues**: 11
- **Designs with spec–RTL discrepancies, RTL bugs, or unreachable RTL/coverpoints**: 19

---

## Design-by-Design Table

| Design Name | Level | Issues |
| :--- | :---: | :--- |
| `dffr_async` | L1 | None |
| `raminfr` | L1 | None |
| `dp_mux2es` | L1 | None |
| `crc_7` | L1 | **Spec–RTL terminology mismatch**: Spec describes a right shift, while RTL shifts bits toward higher bit indices (left shift). |
| `mix_columns` | L1 | None |
| `alu_adder` | L1 | **RTL bug (missing sensitivity)**: Combinational `always` block omits `carry_in` from its sensitivity list—changing `carry_in` alone without changing `x`/`y` fails to recompute outputs ([details](../reference_validation/known_discrepancies/alu_adder/README.md)). |
| `fifo4` | L1 | **Spec–RTL mismatch (unprotected pointers & mixed reset)**: Spec describes full/empty write/read protection, but RTL advances `wp`/`rp` on `we`/`re` without full/empty guards. Also, `wp`/`rp` use asynchronous active-low reset whereas gray bit `gb` uses synchronous reset. |
| `ziptimer` | L1 | **Spec–RTL reset mismatch**: Spec reset wording differs from RTL's synchronous reset of `r_running` and `o_int` (while `r_value` and `r_auto_reload` are not reset by `i_rst`). |
| `a25_wishbone_buf` | L1 | **No reset port**: Relies on `initial` register zero-initialization (`= 'd0`) rather than an explicit reset input. |
| `alu_select` | L1 | None |
| `rtcdate` | L2 | **Spec–RTL timing mismatch**: Spec describes calendar flags as combinational, but RTL updates them synchronously on rising clock edges; Wishbone `ack` is also registered. |
| `idex_stage` | L2 | None |
| `p16c5x_alu` | L2 | **Instrumentation/RTL note**: Multi-bit concatenation lines (37–38) excluded from line instrumentation; `W` and `Z` flag updates reference previously registered `DO`. |
| `vga_controller` | L2 | **Off-by-one counters & asymmetric bounds**: RTL horizontal counter reaches `800` (801 states) and vertical counter reaches `524` (525 states) before rolling over instead of standard 800×525 (`0..799`, `0..524`). RGB pattern area (`hc<480 && vc<400`) and read-address area (`hc<400 && vc<480`) also use mismatched limits. |
| `wishbonearb` | L2 | **Unreachable default mux branch**: `muxSel == 2'b11` (`REQ_OUTPUT_MUX_DEFAULT`) is never assigned during normal operation. |
| `uart_rxsm` | L2 | **Spec–RTL encoding reversal & parity bug**: Spec defines `Len=0` as 7-bit and `Len=1` as 8-bit, but RTL implements the opposite (`Len=0` = 8-bit, `Len=1` = 7-bit). Additionally, RTL enters parity check on 7-bit frames regardless of `ParEn` ([details](../reference_validation/known_discrepancies/uart_rxsm/README.md)). |
| `generic_fifo_ctrl` | L2 | **Subtle read-enable behavior**: Normal-mode `mem_ren` follows `ren` even when the FIFO is empty (read-pointer advancement is separately gated). |
| `spixif` | L2 | **Active-high `SS` polarity & dead code**: RTL uses `SS == 0` for idle and `SS == 1` for active transfers (inverted from typical active-low SPI `SS`), and line 68 (`else if (Ld) Ld <= #1 0;`) is structurally unreachable because `Ld` clears on the same edge `SS` asserts. |
| `fpu_sub` | L2 | None |
| `i2c_slave_model` | L2 | **Address-range mismatch**: RTL declares only 4 memory entries (`mem[3:0]`), but acknowledges memory addresses `0..15` (`sr <= 15`). |
| `ima_adpcm_dec` | L3 | **Spec–RTL reset mismatch & unreachable branch**: Spec describes synchronous reset, but predictor, output, and step-index registers use asynchronous active-high reset. Negative output overflow (line 76) is mathematically unreachable given the 19-bit predictor range. |
| `omsp_register_file` | L3 | None |
| `spi_master` | L3 | **Unreachable prescaler branch & asymmetric shift**: Default `prescallerint` (3-bit) cannot reach `PRESCALLER_SIZE = 8`, making the `else` fallback (line 108) unreachable. Also, `lsbfirst == 0` shifts `shift_reg_out` left but `shift_reg_in` right (`{miso, shift_reg_in[7:1]}`). |
| `bresenham_line` | L3 | None |
| `async_fifo` | L3 | **Simulation-stopping diagnostics**: Overflow/underflow diagnostic checks (lines 226, 232) call `$stop` in RTL and must be excluded from normal passing coverage targets. |
| `aximwr2wbsp` | L3 | **RTL Wishbone cycle bug & 1-cycle address/error lag**: Line 148 drops `o_wb_cyc` whenever `fifo_neck == next_torso` during `o_wb_stb` even without `i_wb_ack`, prematurely terminating multi-beat unacknowledged bursts. Also, `afifo` captures registered `wr_fifo_addr`/`wr_fifo_id` (1-cycle setup) and `efifo_at_tail` lags `efifo` updates by 1 clock. |
| `fpu_addsub` | L3 | None |
| `mdio_slave` | L3 | **Multiple spec–RTL mismatches**: (1) Spec describes synchronous reset, RTL uses asynchronous active-high reset; (2) spec swaps `reg_din` and `reg_dout` roles relative to RTL; (3) spec describes opcode decode after address capture, whereas RTL decodes opcode before PHY/register addresses. |
| `mt48lc8m16a2` | L3 | None |
| `ae18_core` | L3 | **Dead PRNG, unreachable PC/bus states & PCL jump quirk**: `rPRNG` resets to `0` and its XOR feedback locks it at `0` permanently; `wMXNPC` never drives `MXNPC_RESET/ISRH/ISRL` (making `pc_reset`, `pc_isrh`, `pc_isrl` unreachable); `iwb_stb_o` (Q0/Q2) and `dwb_stb_o` (Q1/Q3) are mutually exclusive (`both_buses_waiting` unreachable); writing `aPCL` updates `{rPCU,rPCH,rPCL}` without redirecting `rIWBADR`. |
