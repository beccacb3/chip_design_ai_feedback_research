`timescale 1ns/1ps

// ===== Requirement Group: REQ_BITWISE_AND =====
module tb_REQ_BITWISE_AND;
    reg __req_done = 1'b0;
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
  
  // Task to check and_result
  task check_and_result;
    input [ADDER_WIDTH-1:0] expected;
    input [ADDER_WIDTH-1:0] x_val;
    input [ADDER_WIDTH-1:0] y_val;
    begin
      #1; // Allow combinational logic to settle
      if (and_result !== expected) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_AND] and_result mismatch: x=%0h, y=%0h, expected=%0h, got=%0h", 
               x_val, y_val, expected, and_result); end
      end
    end
  endtask
  
  // Test scenario: and_operands_nonzero
  task test_and_operands_nonzero;
    begin
      $display("  Testing and_operands_nonzero...");
      // Test with various non-zero operand combinations
      x = 8'hA5; y = 8'h5A;
      check_and_result(8'h00, x, y);
      
      x = 8'hFF; y = 8'h0F;
      check_and_result(8'h0F, x, y);
      
      x = 8'hF0; y = 8'h0F;
      check_and_result(8'h00, x, y);
      
      x = 8'hAA; y = 8'h55;
      check_and_result(8'h00, x, y);
      
      x = 8'hC3; y = 8'h3C;
      check_and_result(8'h00, x, y);
      
      x = 8'hFF; y = 8'hFF;
      check_and_result(8'hFF, x, y);
      
      x = 8'h80; y = 8'h80;
      check_and_result(8'h80, x, y);
      
      x = 8'h01; y = 8'h01;
      check_and_result(8'h01, x, y);
    end
  endtask
  
  // Test scenario: and_operand_zero
  task test_and_operand_zero;
    begin
      $display("  Testing and_operand_zero...");
      // Test with one operand being zero
      x = 8'h00; y = 8'hFF;
      check_and_result(8'h00, x, y);
      
      x = 8'hFF; y = 8'h00;
      check_and_result(8'h00, x, y);
      
      x = 8'h00; y = 8'h00;
      check_and_result(8'h00, x, y);
      
      x = 8'h00; y = 8'hA5;
      check_and_result(8'h00, x, y);
      
      x = 8'h5A; y = 8'h00;
      check_and_result(8'h00, x, y);
    end
  endtask
  
  // Test scenario: and_all_ones
  task test_and_all_ones;
    begin
      $display("  Testing and_all_ones...");
      // Test with all ones in one or both operands
      x = 8'hFF; y = 8'hFF;
      check_and_result(8'hFF, x, y);
      
      x = 8'hFF; y = 8'h01;
      check_and_result(8'h01, x, y);
      
      x = 8'h80; y = 8'hFF;
      check_and_result(8'h80, x, y);
      
      x = 8'hFF; y = 8'h00;
      check_and_result(8'h00, x, y);
      
      x = 8'hFF; y = 8'hFF;
      check_and_result(8'hFF, x, y);
    end
  endtask
  
  // Main test sequence
  initial begin
    // Initialize all inputs
    x = 8'h00;
    y = 8'h00;
    carry_in = 1'b0;
    ORsel = 1'b0;
    XORsel = 1'b0;
    
    $display("Starting REQ_BITWISE_AND tests...");
    
    // Run all test scenarios
    test_and_operands_nonzero();
    test_and_operand_zero();
    test_and_all_ones();
    
    // Additional edge cases
    $display("  Testing additional edge cases...");
    
    // Test with random patterns
    for (int i = 0; i < 20; i++) begin
      x = $urandom;
      y = $urandom;
      check_and_result(x & y, x, y);
    end
    
    // Test with specific boundary values
    x = 8'h01; y = 8'hFE;
    check_and_result(8'h00, x, y);
    
    x = 8'h7F; y = 8'h80;
    check_and_result(8'h00, x, y);
    
    x = 8'h55; y = 8'hAA;
    check_and_result(8'h00, x, y);
    
    x = 8'h33; y = 8'hCC;
    check_and_result(8'h00, x, y);
    
    x = 8'h0F; y = 8'hF0;
    check_and_result(8'h00, x, y);
    
    // Verify and_result is combinational (updates with x or y changes)
    x = 8'hA5; y = 8'h5A;
    #1;
    if (and_result !== 8'h00) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_AND] Combinational update check failed for x=0xA5, y=0x5A"); end
    end
    
    // Change only x
    x = 8'hFF;
    #1;
    if (and_result !== (8'hFF & 8'h5A)) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_AND] Combinational update check failed after x change"); end
    end
    
    // Change only y
    y = 8'h0F;
    #1;
    if (and_result !== (8'hFF & 8'h0F)) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_AND] Combinational update check failed after y change"); end
    end
    
    // Verify and_result is independent of control signals
    x = 8'hA5; y = 8'h5A;
    carry_in = 1'b1;
    ORsel = 1'b1;
    XORsel = 1'b1;
    #1;
    if (and_result !== 8'h00) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_AND] and_result should be independent of control signals"); end
    end
    
    // Reset control signals
    carry_in = 1'b0;
    ORsel = 1'b0;
    XORsel = 1'b0;
    
    $display("PASS: [REQ_BITWISE_AND]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
endmodule

// ===== Requirement Group: REQ_BITWISE_OR =====
module tb_REQ_BITWISE_OR;
    reg __req_done = 1'b0;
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
  
  // Task to check OR result
  task check_or_result;
    input [ADDER_WIDTH-1:0] expected;
    input string test_name;
    begin
      #1; // Small delay for combinational logic to settle
      if (or_result !== expected) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_OR] %s: Expected or_result = %0h, got %0h", 
               test_name, expected, or_result); end
      end
    end
  endtask
  
  // Test procedure
  initial begin
    // Initialize inputs
    x = 0;
    y = 0;
    carry_in = 0;
    ORsel = 0;
    XORsel = 0;
    
    // Test 1: or_operands_nonzero
    // Both operands have non-zero values
    x = 8'hA5;  // 1010_0101
    y = 8'h5A;  // 0101_1010
    #1;
    check_or_result(8'hFF, "or_operands_nonzero (A5|5A)");
    
    x = 8'hF0;  // 1111_0000
    y = 8'h0F;  // 0000_1111
    #1;
    check_or_result(8'hFF, "or_operands_nonzero (F0|0F)");
    
    x = 8'h12;  // 0001_0010
    y = 8'h34;  // 0011_0100
    #1;
    check_or_result(8'h36, "or_operands_nonzero (12|34)");
    
    // Test 2: or_operand_zero
    // One operand is zero
    x = 8'h00;
    y = 8'hFF;
    #1;
    check_or_result(8'hFF, "or_operand_zero (00|FF)");
    
    x = 8'hA5;
    y = 8'h00;
    #1;
    check_or_result(8'hA5, "or_operand_zero (A5|00)");
    
    x = 8'h00;
    y = 8'h00;
    #1;
    check_or_result(8'h00, "or_operand_zero (00|00)");
    
    // Test 3: or_all_ones
    // Both operands are all ones
    x = 8'hFF;
    y = 8'hFF;
    #1;
    check_or_result(8'hFF, "or_all_ones (FF|FF)");
    
    // Additional edge cases
    // Random pattern test
    x = 8'h55;  // 0101_0101
    y = 8'hAA;  // 1010_1010
    #1;
    check_or_result(8'hFF, "or_operands_nonzero (55|AA)");
    
    x = 8'h80;  // 1000_0000
    y = 8'h01;  // 0000_0001
    #1;
    check_or_result(8'h81, "or_operands_nonzero (80|01)");
    
    // Verify OR result is combinational - changes with x or y
    x = 8'h0F;
    y = 8'hF0;
    #1;
    check_or_result(8'hFF, "combinational check initial");
    
    // Change only x
    x = 8'hF0;
    #1;
    check_or_result(8'hF0, "combinational check x change");
    
    // Change only y
    y = 8'h0F;
    #1;
    check_or_result(8'hFF, "combinational check y change");
    
    // Verify OR result is independent of control signals
    x = 8'hA5;
    y = 8'h5A;
    ORsel = 1;
    XORsel = 1;
    #1;
    check_or_result(8'hFF, "OR independent of control signals");
    
    ORsel = 0;
    XORsel = 0;
    #1;
    check_or_result(8'hFF, "OR independent of control signals (reset)");
    
    // Verify OR result is independent of carry_in
    x = 8'hA5;
    y = 8'h5A;
    carry_in = 1;
    #1;
    check_or_result(8'hFF, "OR independent of carry_in");
    
    carry_in = 0;
    #1;
    check_or_result(8'hFF, "OR independent of carry_in (reset)");
    
    $display("PASS: [REQ_BITWISE_OR]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_BITWISE_XOR =====
module tb_REQ_BITWISE_XOR;
    reg __req_done = 1'b0;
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
  
  // Task to check XOR result
  task check_xor;
    input [ADDER_WIDTH-1:0] expected;
    input string scenario;
    begin
      #1; // Allow outputs to settle
      if (xor_result !== expected) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_XOR] %s mismatch: expected %0h, got %0h", 
               scenario, expected, xor_result); end
      end
    end
  endtask
  
  // Test procedure
  initial begin
    // Initialize inputs
    x = 0;
    y = 0;
    carry_in = 0;
    ORsel = 0;
    XORsel = 0;
    
    // Scenario: xor_operands_equal
    // Test with equal operands (result should be 0)
    x = 8'hA5;
    y = 8'hA5;
    check_xor(8'h00, "xor_operands_equal");
    
    x = 8'hFF;
    y = 8'hFF;
    check_xor(8'h00, "xor_operands_equal");
    
    x = 8'h00;
    y = 8'h00;
    check_xor(8'h00, "xor_operands_equal");
    
    // Scenario: xor_operands_different
    // Test with different operands
    x = 8'hA5;
    y = 8'h5A;
    check_xor(8'hFF, "xor_operands_different");
    
    x = 8'hF0;
    y = 8'h0F;
    check_xor(8'hFF, "xor_operands_different");
    
    x = 8'hAA;
    y = 8'h55;
    check_xor(8'hFF, "xor_operands_different");
    
    x = 8'h12;
    y = 8'h34;
    check_xor(8'h26, "xor_operands_different");
    
    x = 8'h80;
    y = 8'h01;
    check_xor(8'h81, "xor_operands_different");
    
    // Scenario: xor_operand_zero
    // Test with one operand being zero (result should equal other operand)
    x = 8'h00;
    y = 8'hA5;
    check_xor(8'hA5, "xor_operand_zero");
    
    x = 8'hA5;
    y = 8'h00;
    check_xor(8'hA5, "xor_operand_zero");
    
    x = 8'h00;
    y = 8'hFF;
    check_xor(8'hFF, "xor_operand_zero");
    
    x = 8'hFF;
    y = 8'h00;
    check_xor(8'hFF, "xor_operand_zero");
    
    x = 8'h00;
    y = 8'h00;
    check_xor(8'h00, "xor_operand_zero");
    
    // Test with different control signals to ensure XOR is independent
    // of ORsel and XORsel
    x = 8'hA5;
    y = 8'h5A;
    ORsel = 1;
    XORsel = 1;
    check_xor(8'hFF, "xor_operands_different_with_controls");
    
    x = 8'h00;
    y = 8'hA5;
    ORsel = 0;
    XORsel = 1;
    check_xor(8'hA5, "xor_operand_zero_with_controls");
    
    // Test with different carry_in to ensure XOR is independent
    x = 8'hA5;
    y = 8'hA5;
    carry_in = 1;
    check_xor(8'h00, "xor_operands_equal_with_carry");
    
    // Test all possible bit patterns for a smaller width to be thorough
    // Using 4-bit patterns within 8-bit operands
    for (int i = 0; i < 16; i++) begin
      for (int j = 0; j < 16; j++) begin
        x = i[3:0];
        y = j[3:0];
        check_xor(i[3:0] ^ j[3:0], "exhaustive_4bit");
      end
    end
    
    $display("PASS: [REQ_BITWISE_XOR]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_CARRY_IN_INIT =====
module tb_REQ_CARRY_IN_INIT;
    reg __req_done = 1'b0;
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
  
  // Task to check carry_in initialization
  task check_carry_in_init(input logic cin);
    begin
      // Set inputs with known values
      x = 8'h00;
      y = 8'h00;
      carry_in = cin;
      ORsel = 0;
      XORsel = 0;
      
      // Wait for combinational logic to settle
      #1;
      
      // Check that carry_out[0] equals carry_in
      if (carry_out[0] !== cin) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] carry_out[0] = %b, expected %b (carry_in = %b)", 
               carry_out[0], cin, cin); end
      end
      
      // Also verify with different x/y values to ensure carry_in initialization is independent
      x = 8'hA5;
      y = 8'h5A;
      #1;
      
      if (carry_out[0] !== cin) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] carry_out[0] = %b, expected %b (carry_in = %b, x=0xA5, y=0x5A)", 
               carry_out[0], cin, cin); end
      end
      
      x = 8'hFF;
      y = 8'h01;
      #1;
      
      if (carry_out[0] !== cin) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] carry_out[0] = %b, expected %b (carry_in = %b, x=0xFF, y=0x01)", 
               carry_out[0], cin, cin); end
      end
    end
  endtask
  
  initial begin
    // Test scenario: carry_in_zero
    $display("Testing carry_in = 0");
    check_carry_in_init(0);
    
    // Test scenario: carry_in_one
    $display("Testing carry_in = 1");
    check_carry_in_init(1);
    
    $display("PASS: [REQ_CARRY_IN_INIT]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_ADDITION_WITH_XORSEL =====
module tb_REQ_ADDITION_WITH_XORSEL;
    reg __req_done = 1'b0;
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
  
  // Expected values
  logic [ADDER_WIDTH-1:0] exp_xor_result;
  logic [ADDER_WIDTH-1:0] exp_or_result;
  logic [ADDER_WIDTH-1:0] exp_and_result;
  logic [ADDER_WIDTH:0] exp_carry_out;
  logic [ADDER_WIDTH-1:0] exp_z;
  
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
  
  // Task to check all outputs
  task check_outputs(input string scenario);
    begin
      if (xor_result !== exp_xor_result)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] %s: xor_result mismatch. Expected %0h, got %0h", 
               scenario, exp_xor_result, xor_result); end
      if (or_result !== exp_or_result)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] %s: or_result mismatch. Expected %0h, got %0h", 
               scenario, exp_or_result, or_result); end
      if (and_result !== exp_and_result)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] %s: and_result mismatch. Expected %0h, got %0h", 
               scenario, exp_and_result, and_result); end
      if (carry_out !== exp_carry_out)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] %s: carry_out mismatch. Expected %0h, got %0h", 
               scenario, exp_carry_out, carry_out); end
      if (z !== exp_z)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] %s: z mismatch. Expected %0h, got %0h", 
               scenario, exp_z, z); end
    end
  endtask
  
  // Task to compute expected values
  task compute_expected();
    begin
      int i;
      logic [ADDER_WIDTH:0] carry;
      
      // Bitwise operations
      exp_xor_result = x ^ y;
      exp_or_result = x | y;
      exp_and_result = x & y;
      
      // Addition with carry chain
      carry = 0;
      carry[0] = carry_in;
      
      for (i = 0; i < ADDER_WIDTH; i++) begin
        if (XORsel) begin
          exp_z[i] = exp_xor_result[i] ^ carry[i];
        end else begin
          exp_z[i] = exp_xor_result[i];
        end
        
        // Compute next carry
        if (ORsel) begin
          carry[i+1] = (exp_and_result[i]) | (exp_or_result[i] & carry[i]);
        end else begin
          carry[i+1] = (exp_and_result[i]) | (exp_xor_result[i] & carry[i]);
        end
      end
      
      exp_carry_out = carry;
    end
  endtask
  
  // Test scenarios
  initial begin
    // Test 1: xorsel_enabled - XORsel=1, no carry_in
    x = 8'hA5;
    y = 8'h5A;
    carry_in = 0;
    ORsel = 0;
    XORsel = 1;
    #10;
    compute_expected();
    check_outputs("xorsel_enabled");
    
    // Test 2: xorsel_disabled - XORsel=0, no carry_in
    x = 8'hA5;
    y = 8'h5A;
    carry_in = 0;
    ORsel = 0;
    XORsel = 0;
    #10;
    compute_expected();
    check_outputs("xorsel_disabled");
    
    // Test 3: xorsel_enabled_with_carry - XORsel=1, with carry_in
    x = 8'hA5;
    y = 8'h5A;
    carry_in = 1;
    ORsel = 0;
    XORsel = 1;
    #10;
    compute_expected();
    check_outputs("xorsel_enabled_with_carry");
    
    // Test 4: xorsel_disabled_with_carry - XORsel=0, with carry_in
    x = 8'hA5;
    y = 8'h5A;
    carry_in = 1;
    ORsel = 0;
    XORsel = 0;
    #10;
    compute_expected();
    check_outputs("xorsel_disabled_with_carry");
    
    // Additional edge cases
    // Test 5: All zeros with XORsel=1
    x = 8'h00;
    y = 8'h00;
    carry_in = 0;
    ORsel = 0;
    XORsel = 1;
    #10;
    compute_expected();
    check_outputs("all_zeros_xorsel_enabled");
    
    // Test 6: All ones with XORsel=1 and carry_in
    x = 8'hFF;
    y = 8'hFF;
    carry_in = 1;
    ORsel = 0;
    XORsel = 1;
    #10;
    compute_expected();
    check_outputs("all_ones_xorsel_enabled_carry");
    
    // Test 7: Random values with XORsel=1 and carry_in
    x = 8'h3C;
    y = 8'hC3;
    carry_in = 1;
    ORsel = 0;
    XORsel = 1;
    #10;
    compute_expected();
    check_outputs("random_xorsel_enabled_carry");
    
    // Test 8: Random values with XORsel=0 and carry_in
    x = 8'h3C;
    y = 8'hC3;
    carry_in = 1;
    ORsel = 0;
    XORsel = 0;
    #10;
    compute_expected();
    check_outputs("random_xorsel_disabled_carry");
    
    // Test 9: Boundary values with XORsel=1
    x = 8'h80;
    y = 8'h80;
    carry_in = 0;
    ORsel = 0;
    XORsel = 1;
    #10;
    compute_expected();
    check_outputs("boundary_xorsel_enabled");
    
    // Test 10: Boundary values with XORsel=0
    x = 8'h80;
    y = 8'h80;
    carry_in = 0;
    ORsel = 0;
    XORsel = 0;
    #10;
    compute_expected();
    check_outputs("boundary_xorsel_disabled");
    
    $display("PASS: [REQ_ADDITION_WITH_XORSEL]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_CARRY_PROPAGATION_WITH_ORSEL =====
module tb_REQ_CARRY_PROPAGATION_WITH_ORSEL;
    reg __req_done = 1'b0;
  parameter WIDTH = 8;
  
  logic [WIDTH-1:0] x, y;
  logic carry_in, ORsel, XORsel;
  logic [WIDTH-1:0] xor_result, or_result, and_result;
  logic [WIDTH:0] carry_out;
  logic [WIDTH-1:0] z;
  
  alu_adder #(.ADDER_WIDTH(WIDTH)) dut (
    .x(x), .y(y), .carry_in(carry_in), .ORsel(ORsel), .XORsel(XORsel),
    .carry_out(carry_out), .xor_result(xor_result), .or_result(or_result),
    .and_result(and_result), .z(z)
  );
  
  // Task to check carry propagation
  task check_carry;
    input [WIDTH-1:0] x_val, y_val;
    input cin_val;
    input orsel_val;
    input [WIDTH:0] expected_carry;
    input string scenario;
    begin
      x = x_val;
      y = y_val;
      carry_in = cin_val;
      ORsel = orsel_val;
      XORsel = 0; // Not relevant for carry checks
      #1;
      if (carry_out !== expected_carry) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] %s: carry_out=%0h, expected=%0h", scenario, carry_out, expected_carry); end
      end
    end
  endtask
  
  // Task to compute expected carry for ORsel=0 (standard recurrence)
  function automatic [WIDTH:0] compute_carry_normal;
    input [WIDTH-1:0] x_val, y_val;
    input cin_val;
    logic [WIDTH:0] carry;
    begin
      carry[0] = cin_val;
      for (int i = 0; i < WIDTH; i++) begin
        carry[i+1] = (x_val[i] & y_val[i]) | ((x_val[i] | y_val[i]) & carry[i]);
      end
      compute_carry_normal = carry;
    end
  endfunction
  
  // Task to compute expected carry for ORsel=1 (next carry = OR of operand bits)
  function automatic [WIDTH:0] compute_carry_or_mode;
    input [WIDTH-1:0] x_val, y_val;
    input cin_val;
    logic [WIDTH:0] carry;
    begin
      carry[0] = cin_val;
      for (int i = 0; i < WIDTH; i++) begin
        carry[i+1] = x_val[i] | y_val[i];
      end
      compute_carry_or_mode = carry;
    end
  endfunction
  
  initial begin
    // Test 1: normal_carry_generate - both bits 1, ORsel=0
    x = 8'b00000011; y = 8'b00000011; carry_in = 0; ORsel = 0;
    check_carry(8'b00000011, 8'b00000011, 0, 0, compute_carry_normal(8'b00000011, 8'b00000011, 0), "normal_carry_generate");
    
    // Test 2: normal_carry_propagate - one bit 1, one bit 0, carry_in=1, ORsel=0
    check_carry(8'b00000001, 8'b00000010, 1, 0, compute_carry_normal(8'b00000001, 8'b00000010, 1), "normal_carry_propagate");
    
    // Test 3: normal_carry_kill - both bits 0, carry_in=1, ORsel=0
    check_carry(8'b00000000, 8'b00000000, 1, 0, compute_carry_normal(8'b00000000, 8'b00000000, 1), "normal_carry_kill");
    
    // Test 4: or_mode_nonzero - ORsel=1, operands with some bits set
    check_carry(8'b10101010, 8'b01010101, 0, 1, compute_carry_or_mode(8'b10101010, 8'b01010101, 0), "or_mode_nonzero");
    
    // Test 5: or_mode_zero - ORsel=1, operands all zero
    check_carry(8'b00000000, 8'b00000000, 1, 1, compute_carry_or_mode(8'b00000000, 8'b00000000, 1), "or_mode_zero");
    
    // Test 6: or_mode_without_incoming_carry - ORsel=1, carry_in=0, operands with bits set
    check_carry(8'b11110000, 8'b00001111, 0, 1, compute_carry_or_mode(8'b11110000, 8'b00001111, 0), "or_mode_without_incoming_carry");
    
    // Additional edge cases
    // Test 7: All bits set, ORsel=0, carry_in=1
    check_carry(8'b11111111, 8'b11111111, 1, 0, compute_carry_normal(8'b11111111, 8'b11111111, 1), "all_ones_normal");
    
    // Test 8: All bits set, ORsel=1, carry_in=0
    check_carry(8'b11111111, 8'b11111111, 0, 1, compute_carry_or_mode(8'b11111111, 8'b11111111, 0), "all_ones_or_mode");
    
    // Test 9: Alternating bits, ORsel=0, carry_in=0
    check_carry(8'b10101010, 8'b01010101, 0, 0, compute_carry_normal(8'b10101010, 8'b01010101, 0), "alternating_normal");
    
    // Test 10: Alternating bits, ORsel=1, carry_in=1
    check_carry(8'b10101010, 8'b01010101, 1, 1, compute_carry_or_mode(8'b10101010, 8'b01010101, 1), "alternating_or_mode");
    
    $display("PASS: [REQ_CARRY_PROPAGATION_WITH_ORSEL]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
endmodule

// ===== Combined Top-Level Runner =====
module alu_adder_combined_tb;
    tb_REQ_BITWISE_AND u_REQ_BITWISE_AND();
    tb_REQ_BITWISE_OR u_REQ_BITWISE_OR();
    tb_REQ_BITWISE_XOR u_REQ_BITWISE_XOR();
    tb_REQ_CARRY_IN_INIT u_REQ_CARRY_IN_INIT();
    tb_REQ_ADDITION_WITH_XORSEL u_REQ_ADDITION_WITH_XORSEL();
    tb_REQ_CARRY_PROPAGATION_WITH_ORSEL u_REQ_CARRY_PROPAGATION_WITH_ORSEL();

    initial begin
        wait (u_REQ_BITWISE_AND.__req_done && u_REQ_BITWISE_OR.__req_done && u_REQ_BITWISE_XOR.__req_done && u_REQ_CARRY_IN_INIT.__req_done && u_REQ_ADDITION_WITH_XORSEL.__req_done && u_REQ_CARRY_PROPAGATION_WITH_ORSEL.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
