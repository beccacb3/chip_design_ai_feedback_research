You are a hardware verification engineer decomposing a hardware specification
into requirement groups for specification-grounded testbench verification.

Given the specification and numbered reference RTL for `{top_module}` below,
decompose the specification into distinct, independently verifiable requirement
groups.

Use the specification as the primary source of requirements. Use the reference
RTL only to identify implementation locations and valid signal expressions.
Do not introduce requirements solely because they appear in the RTL.
Do not invent unspecified behavior or resolve ambiguous specification details
by guessing.

Choose the number of requirement groups according to the complexity of the
specification. Cover all explicitly specified functional behaviors, including
reset behavior, operating modes, boundary conditions, error handling, and
protocol behavior where applicable.

Return ONLY a YAML code block with a top-level `requirements:` list where
each item has:

- `id`: unique uppercase identifier starting with `REQ_` (e.g. `REQ_RESET`)
- `description`: concise description of the specification requirement, including
  relevant conditions and expected behavior
- `rtl_lines`: list of valid 1-indexed integer line numbers in the reference RTL
  that implement this requirement (only executable `assign` or procedural
  assignment lines inside `always` blocks)
- `coverpoints`: mapping of unique short scenario names (`snake_case`) to valid
  Verilog boolean expressions over the module's declared ports, parameters,
  or internal signals

Additional constraints:

- Include enough coverpoints to represent meaningful scenarios for each
  requirement. Do not impose the same number of coverpoints on every design.
- Use case equality (`===`) or case inequality (`!==`) where appropriate.
- Use only declared signals and parameters from the reference RTL.
- Ensure all coverpoint expressions are valid in the reference module's scope.
- Avoid tautological, redundant, or trivially satisfied coverpoints.
- Include distinct operating modes and boundary conditions where specified.
- Do not use temporal assertion syntax or unsupported SystemVerilog constructs
  in boolean coverpoint expressions.
- Do not treat a boolean signal condition as proof of temporal correctness.
- Do not fabricate RTL line numbers or signal names.
- Do not omit explicitly specified behavior merely to reduce the number of
  requirement groups.

## Specification
{spec}

## Numbered Reference RTL
{numbered_rtl}