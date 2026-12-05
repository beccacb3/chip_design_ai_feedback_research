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
  
  // Task to check output
  task automatic check_output(input [SIZE-1:0] expected, input string scenario);
    begin
      if (dout !== expected) begin
        $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] %s: dout = %h, expected %h", scenario, dout, expected);
      end
    end
  endtask
  
  // Task to run a test scenario
  task automatic run_test(input [SIZE-1:0] test_in0, input [SIZE-1:0] test_in1, input test_sel, input string scenario);
    begin
      in0 = test_in0;
      in1 = test_in1;
      sel = test_sel;
      #1; // Allow combinational logic to settle
      check_output(test_in0, scenario);
    end
  endtask
  
  initial begin
    // Test 1: default_sel_equal_inputs - sel = 2'b10 (undefined for 1-bit)
    // Using 2-bit value to create undefined state for 1-bit sel
    run_test(8'hA5, 8'hA5, 1'bx, "default_sel_equal_inputs (sel=x)");
    
    // Test 2: default_sel_x_equal_inputs - sel = x
    run_test(8'h3C, 8'h3C, 1'bx, "default_sel_x_equal_inputs");
    
    // Test 3: default_sel_z_equal_inputs - sel = z
    run_test(8'hF0, 8'hF0, 1'bz, "default_sel_z_equal_inputs");
    
    // Additional edge cases with different equal values
    run_test(8'h00, 8'h00, 1'bx, "default_sel_x_equal_inputs (zero)");
    run_test(8'hFF, 8'hFF, 1'bz, "default_sel_z_equal_inputs (max)");
    run_test(8'h55, 8'h55, 1'bx, "default_sel_x_equal_inputs (alternating)");
    
    // Test with different SIZE parameter values
    // Note: We can only test with the instantiated SIZE, but we can test
    // different data patterns within that size
    
    // Test with random-looking equal values
    run_test(8'hA5, 8'hA5, 1'bz, "default_sel_z_equal_inputs (A5)");
    run_test(8'h5A, 8'h5A, 1'bx, "default_sel_x_equal_inputs (5A)");
    
    $display("PASS: [REQ_DEFAULT_EQUAL_INPUTS]");
    $finish;
  end
  
endmodule
