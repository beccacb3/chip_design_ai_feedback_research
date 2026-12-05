`timescale 1ns/1ps

module tb_alu_adder;
  parameter ADDER_WIDTH = 8;
  
  // DUT signals
  logic [ADDER_WIDTH-1:0] x;
  logic [ADDER_WIDTH-1:0] y;
  logic carry_in;
  logic ORsel;
  logic XORsel;
  logic [ADDER_WIDTH-1:0] xor_result;
  logic [ADDER_WIDTH-1:0] or_result;
  logic [ADDER_WIDTH-1:0] and_result;
  logic [ADDER_WIDTH:0] carry_out;
  logic [ADDER_WIDTH-1:0] z;
  
  // DUT instantiation
  alu_adder #(.ADDER_WIDTH(ADDER_WIDTH)) dut (
    .x(x),
    .y(y),
    .carry_in(carry_in),
    .ORsel(ORsel),
    .XORsel(XORsel),
    .carry_out(carry_out),
    .xor_result(xor_result),
    .or_result(or_result),
    .and_result(and_result),
    .z(z)
  );
  
  // Test helper task
  task check_expected;
    input [ADDER_WIDTH-1:0] exp_and;
    input [ADDER_WIDTH-1:0] exp_or;
    input [ADDER_WIDTH-1:0] exp_xor;
    input [ADDER_WIDTH:0] exp_carry;
    input [ADDER_WIDTH-1:0] exp_z;
    input string test_name;
    input string req_id;
    begin
      #1; // Allow outputs to settle
      if (and_result !== exp_and) begin
        $fatal(1, "[%s] FAIL: %s - AND mismatch: expected %0h, got %0h", req_id, test_name, exp_and, and_result);
      end
      if (or_result !== exp_or) begin
        $fatal(1, "[%s] FAIL: %s - OR mismatch: expected %0h, got %0h", req_id, test_name, exp_or, or_result);
      end
      if (xor_result !== exp_xor) begin
        $fatal(1, "[%s] FAIL: %s - XOR mismatch: expected %0h, got %0h", req_id, test_name, exp_xor, xor_result);
      end
      if (carry_out !== exp_carry) begin
        $fatal(1, "[%s] FAIL: %s - Carry mismatch: expected %0h, got %0h", req_id, test_name, exp_carry, carry_out);
      end
      if (z !== exp_z) begin
        $fatal(1, "[%s] FAIL: %s - Z mismatch: expected %0h, got %0h", req_id, test_name, exp_z, z);
      end
    end
  endtask
  
  // Task to compute expected carry chain
  task compute_expected;
    input [ADDER_WIDTH-1:0] x_val;
    input [ADDER_WIDTH-1:0] y_val;
    input carry_in_val;
    input ORsel_val;
    input XORsel_val;
    output [ADDER_WIDTH:0] exp_carry;
    output [ADDER_WIDTH-1:0] exp_z;
    output [ADDER_WIDTH-1:0] exp_and;
    output [ADDER_WIDTH-1:0] exp_or;
    output [ADDER_WIDTH-1:0] exp_xor;
    integer i;
    logic [ADDER_WIDTH:0] carry;
    logic [ADDER_WIDTH-1:0] z_val;
    begin
      exp_and = x_val & y_val;
      exp_or = x_val | y_val;
      exp_xor = x_val ^ y_val;
      
      carry[0] = carry_in_val;
      for (i = 0; i < ADDER_WIDTH; i++) begin
        if (XORsel_val) begin
          z_val[i] = exp_xor[i] ^ carry[i];
        end else begin
          z_val[i] = exp_xor[i];
        end
        
        if (ORsel_val) begin
          carry[i+1] = exp_or[i];
        end else begin
          carry[i+1] = (exp_and[i] & carry[i]) | (exp_xor[i] & carry[i]) | (exp_and[i] & exp_or[i]);
          // Simplified: carry[i+1] = (exp_and[i] & carry[i]) | (exp_xor[i] & carry[i]) | (exp_and[i] & exp_or[i]);
          // Actually standard: carry[i+1] = (exp_and[i] & carry[i]) | (exp_xor[i] & carry[i]) | (exp_and[i] & exp_or[i]);
          // But spec says: carry_out[i+1] = XandY[i] | (XorY[i] & carry[i]) when ORsel=0
          // Let me use the spec formula: carry_out[i+1] = XandY[i] | (XorY[i] & carry[i])
          carry[i+1] = exp_and[i] | (exp_or[i] & carry[i]);
        end
      end
      exp_carry = carry;
      exp_z = z_val;
    end
  endtask
  
  // Test procedure
  initial begin
    // Initialize signals
    x = 0;
    y = 0;
    carry_in = 0;
    ORsel = 0;
    XORsel = 0;
    #10;
    
    // Test 1: [REQ_BITWISE_AND] and_operands_nonzero
    begin
      logic [ADDER_WIDTH:0] exp_c;
      logic [ADDER_WIDTH-1:0] exp_z;
      logic [ADDER_WIDTH-1:0] exp_a, exp_o, exp_x;
      x = 8'hA5;
      y = 8'h5A;
      carry_in = 0;
      ORsel = 0;
      XORsel = 0;
      compute_expected(x, y, carry_in, ORsel, XORsel, exp_c, exp_z, exp_a, exp_o, exp_x);
      check_expected(exp_a, exp_o, exp_x, exp_c, exp_z, "and_operands_nonzero", "REQ_BITWISE_AND");
    end
    
    // Test 2: [REQ_BITWISE_AND] and_operand_zero
    begin
      logic [ADDER_WIDTH:0] exp_c;
      logic [ADDER_WIDTH-1:0] exp_z;
      logic [ADDER_WIDTH-1:0] exp_a, exp_o, exp_x;
      x = 8'hFF;
      y = 8'h00;
      carry_in = 0;
      ORsel = 0;
      XORsel = 0;
      compute_expected(x, y, carry_in, ORsel, XORsel, exp_c, exp_z, exp_a, exp_o, exp_x);
      check_expected(exp_a, exp_o, exp_x, exp_c, exp_z, "and_operand_zero", "REQ_BITWISE_AND");
    end
    
    // Test 3: [REQ_BITWISE_AND] and_all_ones
    begin
      logic [ADDER_WIDTH:0] exp_c;
      logic [ADDER_WIDTH-1:0] exp_z;
      logic [ADDER_WIDTH-1:0] exp_a, exp_o, exp_x;
      x = 8'hFF;
      y = 8'hFF;
      carry_in = 0;
      ORsel = 0;
      XORsel = 0;
      compute_expected(x, y, carry_in, ORsel, XORsel, exp_c, exp_z, exp_a, exp_o, exp_x);
      check_expected(exp_a, exp_o, exp_x, exp_c, exp_z, "and_all_ones", "REQ_BITWISE_AND");
    end
    
    // Test 4: [REQ_BITWISE_OR] or_operands_nonzero
    begin
      logic [ADDER_WIDTH:0] exp_c;
      logic [ADDER_WIDTH-1:0] exp_z;
      logic [ADDER_WIDTH-1:0] exp_a, exp_o, exp_x;
      x = 8'hA5;
      y = 8'h5A;
      carry_in = 0;
      ORsel = 0;
      XORsel = 0;
      compute_expected(x, y, carry_in, ORsel, XORsel, exp_c, exp_z, exp_a, exp_o, exp_x);
      check_expected(exp_a, exp_o, exp_x, exp_c, exp_z, "or_operands_nonzero", "REQ_BITWISE_OR");
    end
    
    // Test 5: [REQ_BITWISE_OR] or_operand_zero
    begin
      logic [ADDER_WIDTH:0] exp_c;
      logic [ADDER_WIDTH-1:0] exp_z;
      logic [ADDER_WIDTH-1:0] exp_a, exp_o, exp_x;
      x = 8'hA5;
      y = 8'h00;
      carry_in = 0;
      ORsel = 0;
      XORsel = 0;
      compute_expected(x, y, carry_in, ORsel, XORsel, exp_c, exp_z, exp_a, exp_o, exp_x);
      check_expected(exp_a, exp_o, exp_x, exp_c, exp_z, "or_operand_zero", "REQ_BITWISE_OR");
    end
    
    // Test 6: [REQ_BITWISE_OR] or_all_ones
    begin
      logic [ADDER_WIDTH:0] exp_c;
      logic [ADDER_WIDTH-1:0] exp_z;
      logic [ADDER_WIDTH-1:0] exp_a, exp_o, exp_x;
      x = 8'hFF;
      y = 8'h00;
      carry_in = 0;
      ORsel = 0;
      XORsel = 0;
      compute_expected(x, y, carry_in, ORsel, XORsel, exp_c, exp_z, exp_a, exp_o, exp_x);
      check_expected(exp_a, exp_o, exp_x, exp_c, exp_z, "or_all_ones", "REQ_BITWISE_OR");
    end
    
    // Test 7: [REQ_BITWISE_XOR] xor_operands_equal
    begin
      logic [ADDER_WIDTH:0] exp_c;
      logic [ADDER_WIDTH-1:0] exp_z;
      logic [ADDER_WIDTH-1:0] exp_a, exp_o, exp_x;
      x = 8'hA5;
      y = 8'hA5;
      carry_in = 0;
      ORsel = 0;
      XORsel = 0;
      compute_expected(x, y, carry_in, ORsel, XORsel, exp_c, exp_z, exp_a, exp_o, exp_x);
      check_expected(exp_a, exp_o, exp_x, exp_c, exp_z, "xor_operands_equal", "REQ_BITWISE_XOR");
    end
    
    // Test 8: [REQ_BITWISE_XOR] xor_operands_different
    begin
      logic [ADDER_WIDTH:0] exp_c;
      logic [ADDER_WIDTH-1:0] exp_z;
      logic [ADDER_WIDTH-1:0] exp_a, exp_o, exp_x;
      x = 8'hA5;
      y = 8'h5A;
      carry_in = 0;
      ORsel = 0;
      XORsel = 0;
      compute_expected(x, y, carry_in, ORsel, XORsel, exp_c, exp_z, exp_a, exp_o, exp_x);
      check_expected(exp_a, exp_o, exp_x, exp_c, exp_z, "xor_operands_different", "REQ_BITWISE_XOR");
    end
    
    // Test 9: [REQ_BITWISE_XOR] xor_operand_zero
    begin
      logic [ADDER_WIDTH:0] exp_c;
      logic [ADDER_WIDTH-1:0] exp_z;
      logic [ADDER_WIDTH-1:0] exp_a, exp_o, exp_x;
      x = 8'hA5;
      y = 8'h00;
      carry_in = 0;
      ORsel = 0;
      XORsel = 0;
      compute_expected(x, y, carry_in, ORsel, XORsel, exp_c, exp_z, exp_a, exp_o, exp_x);
      check_expected(exp_a, exp_o, exp_x, exp_c, exp_z, "xor_operand_zero", "REQ_BITWISE_XOR");
    end
    
    // Test 10: [REQ_CARRY_IN_INIT] carry_in_zero
    begin
      logic [ADDER_WIDTH:0] exp_c;
      logic [ADDER_WIDTH-1:0] exp_z;
      logic [ADDER_WIDTH-1:0] exp_a, exp_o, exp_x;
      x = 8'h01;
      y = 8'h01;
      carry_in = 0;
      ORsel = 0;
      XORsel = 0;
      compute_expected(x, y, carry_in, ORsel, XORsel, exp_c, exp_z, exp_a, exp_o, exp_x);
      check_expected(exp_a, exp_o, exp_x, exp_c, exp_z, "carry_in_zero", "REQ_CARRY_IN_INIT");
    end
    
    // Test 11: [REQ_CARRY_IN_INIT] carry_in_one
    begin
      logic [ADDER_WIDTH:0] exp_c;
      logic [ADDER_WIDTH-1:0] exp_z;
      logic [ADDER_WIDTH-1:0] exp_a, exp_o, exp_x;
      x = 8'h01;
      y = 8'h01;
      carry_in = 1;
      ORsel = 0;
      XORsel = 0;
      compute_expected(x, y, carry_in, ORsel, XORsel, exp_c, exp_z, exp_a, exp_o, exp_x);
      check_expected(exp_a, exp_o, exp_x, exp_c, exp_z, "carry_in_one", "REQ_CARRY_IN_INIT");
    end
    
    // Test 12: [REQ_ADDITION_WITH_XORSEL] xorsel_enabled
    begin
      logic [ADDER_WIDTH:0] exp_c;
      logic [ADDER_WIDTH-1:0] exp_z;
      logic [ADDER_WIDTH-1:0] exp_a, exp_o, exp_x;
      x = 8'hA5;
      y = 8'h5A;
      carry_in = 0;
      ORsel = 0;
      XORsel = 1;
      compute_expected(x, y, carry_in, ORsel, XORsel, exp_c, exp_z, exp_a, exp_o, exp_x);
      check_expected(exp_a, exp_o, exp_x, exp_c, exp_z, "xorsel_enabled", "REQ_ADDITION_WITH_XORSEL");
    end
    
    // Test 13: [REQ_ADDITION_WITH_XORSEL] xorsel_disabled
    begin
      logic [ADDER_WIDTH:0] exp_c;
      logic [ADDER_WIDTH-1:0] exp_z;
      logic [ADDER_WIDTH-1:0] exp_a, exp_o, exp_x;
      x = 8'hA5;
      y = 8'h5A;
      carry_in = 0;
      ORsel = 0;
      XORsel = 0;
      compute_expected(x, y, carry_in, ORsel, XORsel, exp_c, exp_z, exp_a, exp_o, exp_x);
      check_expected(exp_a, exp_o, exp_x, exp_c, exp_z, "xorsel_disabled", "REQ_ADDITION_WITH_XORSEL");
    end
    
    // Test 14: [REQ_ADDITION_WITH_XORSEL] xorsel_enabled_with_carry
    begin
      logic [ADDER_WIDTH:0] exp_c;
      logic [ADDER_WIDTH-1:0] exp_z;
      logic [ADDER_WIDTH-1:0] exp_a, exp_o, exp_x;
      x = 8'hA5;
      y = 8'h5A;
      carry_in = 1;
      ORsel = 0;
      XORsel = 1;
      compute_expected(x, y, carry_in, ORsel, XORsel, exp_c, exp_z, exp_a, exp_o, exp_x);
      check_expected(exp_a, exp_o, exp_x, exp_c, exp_z, "xorsel_enabled_with_carry", "REQ_ADDITION_WITH_XORSEL");
    end
    
    // Test 15: [REQ_ADDITION_WITH_XORSEL] xorsel_disabled_with_carry
    begin
      logic [ADDER_WIDTH:0] exp_c;
      logic [ADDER_WIDTH-1:0] exp_z;
      logic [ADDER_WIDTH-1:0] exp_a, exp_o, exp_x;
      x = 8'hA5;
      y = 8'h5A;
      carry_in = 1;
      ORsel = 0;
      XORsel = 0;
      compute_expected(x, y, carry_in, ORsel, XORsel, exp_c, exp_z, exp_a, exp_o, exp_x);
      check_expected(exp_a, exp_o, exp_x, exp_c, exp_z, "xorsel_disabled_with_carry", "REQ_ADDITION_WITH_XORSEL");
    end
    
    // Test 16: [REQ_CARRY_PROPAGATION_WITH_ORSEL] normal_carry_generate
    begin
      logic [ADDER_WIDTH:0] exp_c;
      logic [ADDER_WIDTH-1:0] exp_z;
      logic [ADDER_WIDTH-1:0] exp_a, exp_o, exp_x;
      x = 8'h01;
      y = 8'h01;
      carry_in = 0;
      ORsel = 0;
      XORsel = 1;
      compute_expected(x, y, carry_in, ORsel, XORsel, exp_c, exp_z, exp_a, exp_o, exp_x);
      check_expected(exp_a, exp_o, exp_x, exp_c, exp_z, "normal_carry_generate", "REQ_CARRY_PROPAGATION_WITH_ORSEL");
    end
    
    // Test 17: [REQ_CARRY_PROPAGATION_WITH_ORSEL] normal_carry_propagate
    begin
      logic [ADDER_WIDTH:0] exp_c;
      logic [ADDER_WIDTH-1:0] exp_z;
      logic [ADDER_WIDTH-1:0] exp_a, exp_o, exp_x;
      x = 8'h01;
      y = 8'h00;
      carry_in = 1;
      ORsel = 0;
      XORsel = 1;
      compute_expected(x, y, carry_in, ORsel, XORsel, exp_c, exp_z, exp_a, exp_o, exp_x);
      check_expected(exp_a, exp_o, exp_x, exp_c, exp_z, "normal_carry_propagate", "REQ_CARRY_PROPAGATION_WITH_ORSEL");
    end
    
    // Test 18: [REQ_CARRY_PROPAGATION_WITH_ORSEL] normal_carry_kill
    begin
      logic [ADDER_WIDTH:0] exp_c;
      logic [ADDER_WIDTH-1:0] exp_z;
      logic [ADDER_WIDTH-1:0] exp_a, exp_o, exp_x;
      x = 8'h00;
      y = 8'h00;
      carry_in = 1;
      ORsel = 0;
      XORsel = 1;
      compute_expected(x, y, carry_in, ORsel, XORsel, exp_c, exp_z, exp_a, exp_o, exp_x);
      check_expected(exp_a, exp_o, exp_x, exp_c, exp_z, "normal_carry_kill", "REQ_CARRY_PROPAGATION_WITH_ORSEL");
    end
    
    // Test 19: [REQ_CARRY_PROPAGATION_WITH_ORSEL] or_mode_nonzero
    begin
      logic [ADDER_WIDTH:0] exp_c;
      logic [ADDER_WIDTH-1:0] exp_z;
      logic [ADDER_WIDTH-1:0] exp_a, exp_o, exp_x;
      x = 8'hA5;
      y = 8'h5A;
      carry_in = 0;
      ORsel = 1;
      XORsel = 1;
      compute_expected(x, y, carry_in, ORsel, XORsel, exp_c, exp_z, exp_a, exp_o, exp_x);
      check_expected(exp_a, exp_o, exp_x, exp_c, exp_z, "or_mode_nonzero", "REQ_CARRY_PROPAGATION_WITH_ORSEL");
    end
    
    // Test 20: [REQ_CARRY_PROPAGATION_WITH_ORSEL] or_mode_zero
    begin
      logic [ADDER_WIDTH:0] exp_c;
      logic [ADDER_WIDTH-1:0] exp_z;
      logic [ADDER_WIDTH-1:0] exp_a, exp_o, exp_x;
      x = 8'h00;
      y = 8'h00;
      carry_in = 0;
      ORsel = 1;
      XORsel = 1;
      compute_expected(x, y, carry_in, ORsel, XORsel, exp_c, exp_z, exp_a, exp_o, exp_x);
      check_expected(exp_a, exp_o, exp_x, exp_c, exp_z, "or_mode_zero", "REQ_CARRY_PROPAGATION_WITH_ORSEL");
    end
    
    // Test 21: [REQ_CARRY_PROPAGATION_WITH_ORSEL] or_mode_without_incoming_carry
    begin
      logic [ADDER_WIDTH:0] exp_c;
      logic [ADDER_WIDTH-1:0] exp_z;
      logic [ADDER_WIDTH-1:0] exp_a, exp_o, exp_x;
      x = 8'h01;
      y = 8'h00;
      carry_in = 0;
      ORsel = 1;
      XORsel = 1;
      compute_expected(x, y, carry_in, ORsel, XORsel, exp_c, exp_z, exp_a, exp_o, exp_x);
      check_expected(exp_a, exp_o, exp_x, exp_c, exp_z, "or_mode_without_incoming_carry", "REQ_CARRY_PROPAGATION_WITH_ORSEL");
    end
    
    // Additional edge case: max values with carry
    begin
      logic [ADDER_WIDTH:0] exp_c;
      logic [ADDER_WIDTH-1:0] exp_z;
      logic [ADDER_WIDTH-1:0] exp_a, exp_o, exp_x;
      x = 8'hFF;
      y = 8'hFF;
      carry_in = 1;
      ORsel = 0;
      XORsel = 1;
      compute_expected(x, y, carry_in, ORsel, XORsel, exp_c, exp_z, exp_a, exp_o, exp_x);
      check_expected(exp_a, exp_o, exp_x, exp_c, exp_z, "max_values_with_carry", "REQ_ADDITION_WITH_XORSEL");
    end
    
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
