`timescale 1ns/1ps

module tb_REQ_DEFAULT_EQUAL_INPUTS;
  parameter SIZE = 8;
  
  // DUT signals
  logic [SIZE-1:0] in0;
  logic [SIZE-1:0] in1;
  logic            sel;
  logic [SIZE-1:0] dout;
  
  // DUT instantiation
  dp_mux2es #(.SIZE(SIZE)) dut (
    .dout(dout),
    .in0(in0),
    .in1(in1),
    .sel(sel)
  );
  
  // Test task to check default case with equal inputs
  task check_default_equal(input [SIZE-1:0] test_in, input logic test_sel, input string scenario);
    begin
      in0 = test_in;
      in1 = test_in;
      sel = test_sel;
      #1; // Allow combinational logic to settle
      
      if (dout !== test_in) begin
        $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] %s: Expected dout = %h, got %h (in0=in1=%h, sel=%b)", 
               scenario, test_in, dout, test_in, test_sel);
      end
    end
  endtask
  
  initial begin
    // Test 1: default_sel_equal_inputs - sel = 2'b10 (undefined for 1-bit)
    // Note: sel is 1-bit, so we can only test 1'b0, 1'b1, 1'bx, 1'bz
    // For 1-bit sel, undefined states are x and z
    
    // Test 1: default_sel_x_equal_inputs - sel = 1'bx
    check_default_equal(8'hA5, 1'bx, "default_sel_x_equal_inputs");
    
    // Test 2: default_sel_z_equal_inputs - sel = 1'bz
    check_default_equal(8'h5A, 1'bz, "default_sel_z_equal_inputs");
    
    // Test 3: default_sel_equal_inputs - sel = 1'bx with different data patterns
    check_default_equal(8'h00, 1'bx, "default_sel_equal_inputs_zero");
    check_default_equal(8'hFF, 1'bx, "default_sel_equal_inputs_max");
    check_default_equal(8'h80, 1'bz, "default_sel_equal_inputs_msb");
    check_default_equal(8'h01, 1'bz, "default_sel_equal_inputs_lsb");
    
    // Test 4: Verify normal operation still works (sanity check)
    in0 = 8'h11;
    in1 = 8'h22;
    sel = 1'b0;
    #1;
    if (dout !== 8'h11) begin
      $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] sel=0 sanity check: Expected 8'h11, got %h", dout);
    end
    
    sel = 1'b1;
    #1;
    if (dout !== 8'h22) begin
      $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] sel=1 sanity check: Expected 8'h22, got %h", dout);
    end
    
    // Test 5: Verify default case with equal inputs and x/z on inputs
    in0 = 8'b1010_1010;
    in1 = 8'b1010_1010;
    sel = 1'bx;
    #1;
    if (dout !== 8'b1010_1010) begin
      $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] default with equal inputs: Expected %h, got %h", 
             8'b1010_1010, dout);
    end
    
    // Test 6: Verify default case with equal inputs and z on inputs
    in0 = 8'b0101_0101;
    in1 = 8'b0101_0101;
    sel = 1'bz;
    #1;
    if (dout !== 8'b0101_0101) begin
      $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] default with z sel: Expected %h, got %h", 
             8'b0101_0101, dout);
    end
    
    // Test 7: Test with different SIZE parameter (SIZE=1)
    // Re-instantiate with SIZE=1 for edge case testing
    // Note: We can't easily re-instantiate, so we'll test with the current SIZE
    // and verify the behavior is consistent
    
    // Test 8: Test with all possible equal input values for SIZE=8
    for (int i = 0; i < 256; i++) begin
      check_default_equal(i[7:0], 1'bx, $sformatf("default_sel_x_equal_inputs_val_%0d", i));
      check_default_equal(i[7:0], 1'bz, $sformatf("default_sel_z_equal_inputs_val_%0d", i));
    end
    
    // All tests passed
    $display("PASS: [REQ_DEFAULT_EQUAL_INPUTS]");
    $finish;
  end

endmodule
