The testbench below failed these checks:

{feedback}

Analyze the failures against the original specification.

Identify the most likely root causes, considering:
- Incorrect expected values or assertions.
- Incorrect stimulus or test sequencing.
- Clock timing, reset timing, and simulation race conditions.
- Uninitialized or undefined signal values.
- Missing or incorrectly interpreted specification requirements.
- Missing coverage scenarios, when relevant to the feedback.

Do not assume that every failed check is incorrect.
Do not change the DUT or reinterpret the specification merely
to make the testbench pass.

For each relevant failure, briefly state:
1. The observed failure.
2. The likely root cause.
3. The specification requirement involved.
4. The recommended testbench correction.

Prioritize actionable findings supported by the available evidence.
Preserve valid checks and existing specification requirements.

Limit your response to 300 words.
Do not reproduce the testbench.
Do not write code yet.

## Testbench
{testbench}

## Evidence-grounded diagnosis

- Prioritize actual compiler and elaboration errors.
- If compilation failed, simulation behavior is unobserved.
- Do not invent functional failures or coverage results.
- Distinguish observed failures from hypothetical issues.
- If golden simulation failed, diagnose the actual mismatch
  before attempting coverage closure.
- Check expected values against previous stimulus and the
  original specification.
- Do not assume that increasing delays fixes a timing problem.
- Preserve the original DUT interface and specification intent.
- A proposed repair is not verified until it is recompiled
  and simulated.
