Using your explanation above, rewrite the full SystemVerilog testbench to fix
the problems. Keep `$fatal(1, "FAIL: ...");` on any check mismatch and
`$finish;` when all checks pass. Return the complete testbench inside a single
```systemverilog code block.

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
