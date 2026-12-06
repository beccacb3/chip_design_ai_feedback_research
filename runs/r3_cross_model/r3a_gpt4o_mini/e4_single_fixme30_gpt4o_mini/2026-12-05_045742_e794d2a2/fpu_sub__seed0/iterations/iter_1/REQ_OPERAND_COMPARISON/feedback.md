### Requirement Group `[REQ_OPERAND_COMPARISON]`
Requirement: When enabled, the module compares the exponents and mantissas of the two
operands to determine their relative magnitudes. It sets flags indicating
whether exponent_a is greater than exponent_b, whether they are equal,
whether mantissa_a is greater than or equal to mantissa_b, and finally
whether operand a is greater than or equal to operand b considering both
exponent and mantissa.

- Group simulation status: PASS
- Requirement RTL code coverage: 100% (covered lines: [85, 86, 87, 88], uncovered lines: [])
- Requirement functional coverage: 83% (hit scenarios: ['exponent_a_greater', 'exponent_a_equal', 'exponent_a_less', 'equal_exponent_mantissa_a_equal', 'equal_exponent_mantissa_a_less'], missed scenarios: ['equal_exponent_mantissa_a_greater'])

Update the testbench to thoroughly test and verify `[REQ_OPERAND_COMPARISON]` while keeping all other passing requirement groups intact.
