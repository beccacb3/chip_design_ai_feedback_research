You are a hardware verification engineer decomposing a hardware specification
into requirement groups for specification-grounded testbench verification.

Given the specification and numbered reference RTL for `{top_module}` below,
identify distinct, independently verifiable functional requirements.

## 1. Specification fidelity

- Use the specification as the primary source of requirements.
- Use reference RTL only to identify implementation locations and valid
  signal expressions.
- Do not invent unspecified behavior.
- Do not resolve ambiguous specification details by guessing.
- Cover all explicitly specified runtime behaviors, including reset,
  operating modes, disabled operations, boundary conditions, error handling,
  concurrent operations, and protocol behavior where applicable.
- Choose the number of requirement groups according to design complexity.
- Describe both the triggering conditions and expected behavior.

## 2. Requirement scope

This framework measures runtime functional behavior.

Do not create separate runtime requirement groups for:
- Module names or port declarations.
- Signal declarations or internal storage declarations.
- Parameter declarations or fixed parameter values.
- Structural properties that require separate elaboration configurations.

Such properties require separate structural or parameterization checks.

Do not omit runtime behaviors associated with these properties.

## 3. RTL line mapping

Every requirement must contain at least one supported RTL line.

Select ONLY lines containing executable assignments, such as:

    q <= d;
    count = count + 1;
    assign out = a & b;
    memory[address] <= data;

NEVER select lines containing only:
- Module or port declarations.
- Parameter, wire, reg, or logic declarations.
- always or initial block headers.
- if, else, case, or loop headers without assignments.
- begin, end, endcase, or endmodule.
- Comments or blank lines.

For conditional assignments, select the assignment itself,
not the preceding condition or always block header.

Multiple requirements may reference the same assignment when it
implements multiple specified behaviors.

For behaviors involving the absence of an assignment, map the
relevant controlled assignment or observable output assignment.
Do not claim that executing this line proves the absence behavior.

Copy exact line numbers from the numbered reference RTL.
Do not fabricate or estimate line numbers.

## 4. Functional coverpoints

Each requirement must contain meaningful runtime scenario coverpoints.

Every coverpoint must:
- Be a valid Verilog boolean expression.
- Use only signals and parameters declared in the reference RTL.
- Be evaluable within the reference module's scope.
- Represent a meaningful condition associated with the requirement.
- Be potentially reachable during normal operation.

Prefer combinations of control signals, input values, operating modes,
and boundary conditions that distinguish meaningful scenarios.

Avoid:
- Constant expressions such as '1' or '1'b1'.
- Expressions that are always true because of signal widths.
- Expressions depending only on fixed parameter values.
- Unreachable parameter configurations.
- Bare multibit signals used as boolean expressions.
- Redundant or trivially satisfied scenarios.
- Invented signals or testbench-only variables.
- Temporal assertion syntax, $past, $rose, or $fell.

For sequential behavior, describe the temporal expectation in the
requirement description. Use instantaneous coverpoints to represent
relevant operating scenarios.

A coverpoint hit indicates scenario occurrence, not proof that
the expected behavior was correctly checked.

## 5. Output format

Return ONLY a YAML code block containing a top-level requirements list.

Each item must contain:
- id: unique uppercase identifier beginning with REQ_
- description: specification-grounded functional requirement
- rtl_lines: list of supported 1-indexed RTL assignment line numbers
- coverpoints: mapping of snake_case scenario names to quoted
  Verilog boolean expressions

Before returning the YAML, verify that:
1. Every requirement is supported by the specification.
2. Every RTL line contains an executable assignment.
3. Every referenced signal exists in the reference RTL.
4. No coverpoint is constant, tautological, or obviously unreachable.
5. All explicitly specified runtime behaviors are represented.
6. Temporal behavior is not confused with instantaneous coverage.


## Verilog expression examples

Hardware signals are numeric bit vectors, not strings.
Never compare a signal against an empty string or empty literal.
Never use expressions such as signal != ''.

Examples of valid scenario expressions:
- enable == 1'b1
- enable == 1'b0
- address == 0
- address == depth - 1
- data == 8'h00
- data == 8'hFF
- enable == 1'b1 && write_addr != read_addr

These are illustrative examples only. Adapt signal names,
widths, values, and conditions to the actual specification and RTL.

Do not merely replace a bare signal with an arbitrary comparison.
Choose meaningful scenarios, including distinct input values,
operating modes, and relevant boundary conditions.

Combine conditions when a requirement depends on their
simultaneous occurrence.

A clock level is not a clock edge.
A nonzero address is not an address transition.
A data value is not proof of correct data transfer.

Use scenario names that accurately describe the expression.
Do not claim temporal events that instantaneous expressions
cannot detect.


## Requirement granularity

Decompose the specification into cohesive behavioral
requirements, not individual RTL statements.

- Prefer approximately 4-10 requirement groups per design.
- Use additional groups only when necessary to preserve
  distinct specification behaviors.
- Combine related RTL statements into one behavioral group.
- Represent different scenarios using multiple coverpoints
  within a group.
- Do not create separate requirements for every FSM state,
  register assignment, internal signal, or function call.
- Do not omit specified behaviors to satisfy a group count.
- Distinguish runtime scenarios from elaboration-time
  parameter configurations.
- Do not require mutually exclusive parameter configurations
  unless the evaluation explicitly supports both.
- Do not use constant expressions as coverpoints.
- Coverpoints measure scenario occurrence, not proof of
  functional correctness.

## Specification
{spec}

## Numbered Reference RTL
{numbered_rtl}
