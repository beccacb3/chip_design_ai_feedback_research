module tb_REQ_CARRY_IN_INIT;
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
  
  // Task to check carry_in initialization
  task check_carry_init(input logic cin, input string scenario);
    // Set up simple test case
    x = 8'h00;
    y = 8'h00;
    carry_in = cin;
    ORsel = 0;
    XORsel = 0;
    
    // Wait for combinational logic to settle
    #1;
    
    // Check that carry_out[0] equals carry_in
    if (carry_out[0] !== cin) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: carry_out[0] = %b, expected %b", 
             scenario, carry_out[0], cin);
    end
    
    // Check that z[0] reflects carry_in (since x[0]=0, y[0]=0, XORsel=0)
    // z[0] = XxorY[0] ^ (carry_out[0] & ~XORsel) = 0 ^ cin = cin
    if (z[0] !== cin) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: z[0] = %b, expected %b", 
             scenario, z[0], cin);
    end
    
    // Verify with non-zero operands to ensure carry propagates correctly
    x = 8'h01;
    y = 8'h00;
    #1;
    
    // Expected: 1 + 0 + cin = 1 + cin
    // carry_out[0] should still be cin
    if (carry_out[0] !== cin) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: carry_out[0] = %b, expected %b after x=1", 
             scenario, carry_out[0], cin);
    end
    
    // z[0] = 1 ^ cin (since x[0]=1, y[0]=0, XORsel=0)
    if (z[0] !== (1'b1 ^ cin)) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: z[0] = %b, expected %b after x=1", 
             scenario, z[0], 1'b1 ^ cin);
    end
    
    // Check carry propagation for x=1, y=0, cin=1
    // carry_out[1] = XandY[0] | (XorY[0] & carry_out[0] & ~ORsel)
    //              = 0 | (1 & cin & 1) = cin
    if (carry_out[1] !== (1'b0 | (1'b1 & cin & 1'b1))) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: carry_out[1] = %b, expected %b", 
             scenario, carry_out[1], 1'b0 | (1'b1 & cin & 1'b1));
    end
    
    $display("  %s: carry_in=%b initialized correctly", scenario, cin);
  endtask
  
  initial begin
    $display("Starting REQ_CARRY_IN_INIT tests");
    
    // Test carry_in = 0
    check_carry_init(1'b0, "carry_in_zero");
    
    // Test carry_in = 1
    check_carry_init(1'b1, "carry_in_one");
    
    // Additional edge case: full addition with carry_in
    // Test with all ones to check carry propagation
    x = 8'hFF;
    y = 8'h00;
    carry_in = 1'b1;
    ORsel = 0;
    XORsel = 0;
    #1;
    
    // Expected: 0xFF + 0 + 1 = 0x100
    // carry_out[0] should be 1
    if (carry_out[0] !== 1'b1) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] carry_in_one: carry_out[0] = %b, expected 1 for 0xFF+1", 
             carry_out[0]);
    end
    
    // z should be 0x00 (0xFF + 1 = 0x100, lower 8 bits = 0x00)
    if (z !== 8'h00) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] carry_in_one: z = %h, expected 00 for 0xFF+1", z);
    end
    
    // carry_out[8] should be 1 (overflow)
    if (carry_out[ADDER_WIDTH] !== 1'b1) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] carry_in_one: carry_out[8] = %b, expected 1 for 0xFF+1", 
             carry_out[ADDER_WIDTH]);
    end
    
    // Test with XORsel=1 to verify carry_in still initializes correctly
    x = 8'h00;
    y = 8'h00;
    carry_in = 1'b1;
    ORsel = 0;
    XORsel = 1;
    #1;
    
    // carry_out[0] should still be carry_in
    if (carry_out[0] !== 1'b1) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] carry_in_one: carry_out[0] = %b, expected 1 with XORsel=1", 
             carry_out[0]);
    end
    
    // With XORsel=1, z[0] = XxorY[0] ^ (carry_out[0] & ~XORsel) = 0 ^ 0 = 0
    if (z[0] !== 1'b0) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] carry_in_one: z[0] = %b, expected 0 with XORsel=1", 
             z[0]);
    end
    
    // Test with ORsel=1 to verify carry propagation
    x = 8'h01;
    y = 8'h00;
    carry_in = 1'b1;
    ORsel = 1;
    XORsel = 0;
    #1;
    
    // carry_out[0] should be carry_in
    if (carry_out[0] !== 1'b1) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] carry_in_one: carry_out[0] = %b, expected 1 with ORsel=1", 
             carry_out[0]);
    end
    
    // carry_out[1] = XandY[0] | (XorY[0] & carry_out[0] & ~ORsel)
    //              = 0 | (1 & 1 & 0) = 0
    if (carry_out[1] !== 1'b0) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] carry_in_one: carry_out[1] = %b, expected 0 with ORsel=1", 
             carry_out[1]);
    end
    
    $display("PASS: [REQ_CARRY_IN_INIT]");
    $finish;
  end

endmodule
