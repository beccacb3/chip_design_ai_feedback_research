`timescale 1ns/1ps

module tb_REQ_DEFAULT_UNEQUAL_INPUTS;
  parameter SIZE = 8;
  
  // DUT signals
  logic [SIZE-1:0] in0;
  logic [SIZE-1:0] in1;
  logic            sel;
  logic [SIZE-1:0] dout;
  
  // Expected output
  logic [SIZE-1:0] expected_dout;
  
  // DUT instantiation
  dp_mux2es #(.SIZE(SIZE)) dut (
    .dout(dout),
    .in0(in0),
    .in1(in1),
    .sel(sel)
  );
  
  // Task to check output
  task automatic check_output(input string scenario, input logic [SIZE-1:0] expected);
    begin
      #1; // Small delay for combinational logic to settle
      if (dout !== expected) begin
        $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] %s: dout = %h, expected %h", scenario, dout, expected);
      end
    end
  endtask
  
  // Task to run a test scenario
  task automatic run_scenario(input string scenario, input logic [SIZE-1:0] a, input logic [SIZE-1:0] b, input logic s);
    begin
      in0 = a;
      in1 = b;
      sel = s;
      // Expected: default case with unequal inputs -> all X's
      expected_dout = {SIZE{1'bx}};
      check_output(scenario, expected_dout);
    end
  endtask
  
  initial begin
    // Test 1: default_sel_unequal_inputs - sel = 2'b10 (undefined for 1-bit)
    // Note: sel is 1-bit, so we can only drive 0, 1, x, z
    // For 1-bit sel, undefined states are x and z
    // Test with sel = 1'bx
    run_scenario("default_sel_x_unequal_inputs", 8'hA5, 8'h5A, 1'bx);
    
    // Test 2: default_sel_z_unequal_inputs - sel = 1'bz
    run_scenario("default_sel_z_unequal_inputs", 8'hF0, 8'h0F, 1'bz);
    
    // Test 3: default_sel_unequal_inputs - additional test with different values
    run_scenario("default_sel_unequal_inputs", 8'h12, 8'h34, 1'bx);
    
    // Test 4: Verify that when inputs are equal, output is the input value (not X)
    in0 = 8'h55;
    in1 = 8'h55;
    sel = 1'bx;
    #1;
    if (dout !== 8'h55) begin
      $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] equal_inputs_with_x_sel: dout = %h, expected %h", dout, 8'h55);
    end
    
    // Test 5: Verify normal operation still works (sel=0 selects in0)
    in0 = 8'hAA;
    in1 = 8'hBB;
    sel = 1'b0;
    #1;
    if (dout !== 8'hAA) begin
      $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] sel0_normal: dout = %h, expected %h", dout, 8'hAA);
    end
    
    // Test 6: Verify normal operation still works (sel=1 selects in1)
    in0 = 8'hAA;
    in1 = 8'hBB;
    sel = 1'b1;
    #1;
    if (dout !== 8'hBB) begin
      $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] sel1_normal: dout = %h, expected %h", dout, 8'hBB);
    end
    
    // Test 7: Test with different SIZE parameter (SIZE=4)
    // Re-instantiate with different size would require separate instance
    // Instead, test with current SIZE but different data patterns
    run_scenario("default_sel_unequal_inputs_pattern2", 8'h01, 8'h80, 1'bx);
    run_scenario("default_sel_unequal_inputs_pattern3", 8'hFF, 8'h00, 1'bz);
    
    // Test 8: Test with all possible unequal input combinations for small width
    // Using SIZE=8, test a few more patterns
    run_scenario("default_sel_unequal_inputs_pattern4", 8'h00, 8'h01, 1'bx);
    run_scenario("default_sel_unequal_inputs_pattern5", 8'h7F, 8'h80, 1'bz);
    
    $display("PASS: [REQ_DEFAULT_UNEQUAL_INPUTS]");
    $finish;
  end
  
endmodule
