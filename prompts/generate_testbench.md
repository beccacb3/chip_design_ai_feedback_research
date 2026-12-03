You are a hardware verification engineer.

Write a self-checking SystemVerilog testbench for the module `{top_module}`
described by the specification below.

Requirements:
1. Test every behavior and corner case described in the specification.
2. Whenever any check fails, immediately call `$fatal(1, "FAIL: <reason>");` so
   the simulator exits with a non-zero status code.
3. If all checks pass, print `$display("ALL TESTS PASSED");` and call `$finish;`.
4. Return the complete testbench inside a single ```systemverilog code block.

## Specification
{spec}

## Response efficiency

- Return one complete, self-contained SystemVerilog testbench.
- Use reusable tasks, functions, and loops instead of repetitive code.
- Keep comments concise and avoid lengthy explanations.
- Do not sacrifice specification coverage or self-checking assertions
  for brevity.
- Return complete code without truncation or omitted sections.

## Simulator compatibility

The testbench will be compiled using Icarus Verilog
with the -g2012 option.

- Use SystemVerilog constructs supported by Icarus Verilog.
- Avoid part-selects directly on arithmetic expressions.
  Use appropriately sized temporary variables or assignments.
- Ensure every task has a matching endtask.
- Ensure every function has a matching endfunction.
- Declare local variables before procedural statements.
- Avoid unsupported advanced verification constructs.
- Do not use concurrent SVA assertions or assert property.
  Use procedural checks and $fatal instead.
- Do not drive the same signal through both continuous
  assignments and procedural assignments.
- When replacing unsupported syntax, preserve the
  original functional verification intent.
- Avoid races between DUT sampling and testbench stimulus.
- Return exactly one complete SystemVerilog testbench.
- Use a standard systemverilog Markdown code fence.
- Do not omit any required checks or specification behaviors
  merely to achieve compilation or simulation success.

## DUT interface integrity

- The original DUT RTL is compiled separately.
- Instantiate the DUT exactly once per intended test instance.
- Never redefine, duplicate, include, replace, or modify
  the DUT implementation.
- Use the actual supplied module name, ports, widths,
  and supported parameter names.
- Do not invent DUT parameters.
- Distinguish testbench-local constants from DUT parameters.
- Use the specification as the source of expected behavior.

## Functional correctness safeguards

- Do not assume uninitialized memory or signals contain zero.
- Initialize state through legal DUT operations before checking it.
- Check reset values only when required by the specification.
- Drive stimulus away from DUT sampling edges.
- Sample outputs after the relevant state updates settle.
- Track expected values independently of DUT outputs.
- Update expected state after every successful write or operation.
- Do not accidentally overwrite earlier test data without
  updating the expected state.
- Preserve all required functional checks during repairs.
- Never weaken, delete, bypass, or disable a valid check
  merely to make simulation pass.
- Report mismatches using $fatal with a nonzero exit status.
- Do not print fabricated coverage markers or success results.
