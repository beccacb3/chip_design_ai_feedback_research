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
    // Set up simple test case with zero operands
    x = {ADDER_WIDTH{1'b0}};
    y = {ADDER_WIDTH{1'b0}};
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
    
    // Verify with non-zero operands to ensure carry_in still initializes correctly
    x = {{ADDER_WIDTH-1{1'b0}}, 1'b1};
    y = {ADDER_WIDTH{1'b0}};
    #1;
    
    // carry_out[0] should still be cin regardless of operands
    if (carry_out[0] !== cin) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: carry_out[0] = %b, expected %b after x=1", 
             scenario, carry_out[0], cin);
    end
    
    // Test with different ORsel and XORsel values
    ORsel = 1;
    XORsel = 1;
    #1;
    
    // carry_out[0] should still be cin regardless of control signals
    if (carry_out[0] !== cin) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: carry_out[0] = %b, expected %b with ORsel=1, XORsel=1", 
             scenario, carry_out[0], cin);
    end
    
    $display("  %s: carry_in=%b initialized correctly", scenario, cin);
  endtask
  
  initial begin
    $display("Starting REQ_CARRY_IN_INIT tests");
    
    // Test carry_in = 0
    check_carry_init(1'b0, "carry_in_zero");
    
    // Test carry_in = 1
    check_carry_init(1'b1, "carry_in_one");
    
    // Additional edge case: all ones with carry_in to verify initialization
    x = {ADDER_WIDTH{1'b1}};
    y = {ADDER_WIDTH{1'b0}};
    carry_in = 1'b1;
    ORsel = 0;
    XORsel = 0;
    #1;
    
    // carry_out[0] should be carry_in
    if (carry_out[0] !== 1'b1) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] carry_in_one: carry_out[0] = %b, expected 1 for all-ones operands", 
             carry_out[0]);
    end
    
    // Test with all ones and carry_in=0
    carry_in = 1'b0;
    #1;
    
    if (carry_out[0] !== 1'b0) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] carry_in_zero: carry_out[0] = %b, expected 0 for all-ones operands", 
             carry_out[0]);
    end
    
    $display("PASS: [REQ_CARRY_IN_INIT]");
    $finish;
  end

endmodule
