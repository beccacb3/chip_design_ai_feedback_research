`timescale 1ns/1ps

module tb_REQ_ADDITION_WITH_XORSEL;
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
  logic [ADDER_WIDTH:0]   carry_out;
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
  
  // Task to check z output
  task check_z(input [ADDER_WIDTH-1:0] expected_z, input string scenario);
    if (z !== expected_z) begin
      $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] %s: z mismatch. Expected %0h, got %0h", scenario, expected_z, z);
    end
  endtask
  
  // Task to check carry_out
  task check_carry_out(input [ADDER_WIDTH:0] expected_carry, input string scenario);
    if (carry_out !== expected_carry) begin
      $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] %s: carry_out mismatch. Expected %0h, got %0h", scenario, expected_carry, carry_out);
    end
  endtask
  
  // Task to run a test scenario
  task run_test(input [ADDER_WIDTH-1:0] test_x, 
                input [ADDER_WIDTH-1:0] test_y,
                input test_carry_in,
                input test_XORsel,
                input test_ORsel,
                input string scenario);
    logic [ADDER_WIDTH-1:0] expected_z;
    logic [ADDER_WIDTH:0] expected_carry;
    logic [ADDER_WIDTH-1:0] XxorY;
    logic [ADDER_WIDTH-1:0] XandY;
    logic [ADDER_WIDTH-1:0] XorY;
    
    // Set inputs
    x = test_x;
    y = test_y;
    carry_in = test_carry_in;
    XORsel = test_XORsel;
    ORsel = test_ORsel;
    
    // Compute expected values
    XxorY = x ^ y;
    XandY = x & y;
    XorY = x | y;
    
    // Compute expected z and carry_out based on full specification
    // Carry propagation: XandY[i] | (XorY[i] & carry & ORsel)
    // When ORsel=0, carry only propagates through AND term
    expected_carry[0] = carry_in;
    for (int i = 0; i < ADDER_WIDTH; i++) begin
      // z bit: XOR of XxorY and carry, gated by XORsel
      if (XORsel) begin
        expected_z[i] = XxorY[i] ^ expected_carry[i];
      end else begin
        expected_z[i] = XxorY[i];
      end
      // Carry propagation: AND term always generates carry, OR term only with ORsel
      expected_carry[i+1] = XandY[i] | (XorY[i] & expected_carry[i] & ORsel);
    end
    
    // Wait for combinational logic to settle
    #1;
    
    // Check outputs
    check_z(expected_z, scenario);
    check_carry_out(expected_carry, scenario);
    
    // Also verify logical outputs are correct
    if (xor_result !== XxorY) begin
      $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] %s: xor_result mismatch", scenario);
    end
    if (or_result !== XorY) begin
      $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] %s: or_result mismatch", scenario);
    end
    if (and_result !== XandY) begin
      $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] %s: and_result mismatch", scenario);
    end
  endtask
  
  // Main test sequence
  initial begin
    // Test 1: xorsel_enabled - XORsel=1, no carry, ORsel=0
    run_test(8'h3C, 8'h5A, 1'b0, 1'b1, 1'b0, "xorsel_enabled");
    
    // Test 2: xorsel_disabled - XORsel=0, no carry, ORsel=0
    run_test(8'h3C, 8'h5A, 1'b0, 1'b0, 1'b0, "xorsel_disabled");
    
    // Test 3: xorsel_enabled_with_carry - XORsel=1, with carry, ORsel=0
    run_test(8'h3C, 8'h5A, 1'b1, 1'b1, 1'b0, "xorsel_enabled_with_carry");
    
    // Test 4: xorsel_disabled_with_carry - XORsel=0, with carry, ORsel=0
    run_test(8'h3C, 8'h5A, 1'b1, 1'b0, 1'b0, "xorsel_disabled_with_carry");
    
    // Additional edge cases with ORsel=1 to test full carry propagation
    run_test(8'h3C, 8'h5A, 1'b0, 1'b1, 1'b1, "xorsel_enabled_orsel1");
    run_test(8'h3C, 8'h5A, 1'b1, 1'b1, 1'b1, "xorsel_enabled_carry_orsel1");
    
    // All zeros
    run_test(8'h00, 8'h00, 1'b0, 1'b1, 1'b0, "xorsel_enabled_zeros");
    run_test(8'h00, 8'h00, 1'b0, 1'b0, 1'b0, "xorsel_disabled_zeros");
    
    // All ones
    run_test(8'hFF, 8'hFF, 1'b0, 1'b1, 1'b0, "xorsel_enabled_ones");
    run_test(8'hFF, 8'hFF, 1'b0, 1'b0, 1'b0, "xorsel_disabled_ones");
    
    // Random values with carry
    run_test(8'hA5, 8'h5A, 1'b1, 1'b1, 1'b0, "xorsel_enabled_random_carry");
    run_test(8'hA5, 8'h5A, 1'b1, 1'b0, 1'b0, "xorsel_disabled_random_carry");
    
    // Test with different width values (using max values)
    run_test(8'h7F, 8'h80, 1'b1, 1'b1, 1'b0, "xorsel_enabled_boundary");
    run_test(8'h7F, 8'h80, 1'b1, 1'b0, 1'b0, "xorsel_disabled_boundary");
    
    $display("PASS: [REQ_ADDITION_WITH_XORSEL]");
    $finish;
  end

endmodule
