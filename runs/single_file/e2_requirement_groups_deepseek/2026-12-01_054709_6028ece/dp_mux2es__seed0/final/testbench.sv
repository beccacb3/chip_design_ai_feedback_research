`timescale 1ns/1ps

module tb_dp_mux2es;

  // Parameters
  parameter SIZE = 8;
  
  // DUT signals
  logic [SIZE-1:0] in0;
  logic [SIZE-1:0] in1;
  logic            sel;
  logic [SIZE-1:0] dout;
  
  // Testbench local variables
  logic [SIZE-1:0] expected;
  int test_count = 0;
  
  // Instantiate DUT
  dp_mux2es #(.SIZE(SIZE)) dut (
    .dout(dout),
    .in0(in0),
    .in1(in1),
    .sel(sel)
  );
  
  // Task to check output
  task automatic check_output(input [SIZE-1:0] exp, input string test_name, input string req_id);
    begin
      test_count++;
      if (dout !== exp) begin
        $fatal(1, "[%s] FAIL: %s - Expected %h, got %h", req_id, test_name, exp, dout);
      end
    end
  endtask
  
  // Task to apply stimulus and check
  task automatic apply_test(input [SIZE-1:0] a, input [SIZE-1:0] b, input s, input [SIZE-1:0] exp, input string test_name, input string req_id);
    begin
      in0 = a;
      in1 = b;
      sel = s;
      #1; // Small delay for combinational logic to settle
      check_output(exp, test_name, req_id);
    end
  endtask
  
  // Initial block for test sequence
  initial begin
    // Initialize inputs
    in0 = '0;
    in1 = '0;
    sel = 0;
    #1;
    
    // ============================================
    // [REQ_SEL_HIGH] Tests
    // ============================================
    
    // Test sel_high: basic selection of in1
    apply_test(8'h00, 8'hFF, 1'b1, 8'hFF, "sel_high_basic", "REQ_SEL_HIGH");
    
    // Test sel_high_distinct_data: different data values
    apply_test(8'hAA, 8'h55, 1'b1, 8'h55, "sel_high_distinct", "REQ_SEL_HIGH");
    
    // Test sel_high_same_data: same data on both inputs
    apply_test(8'h3C, 8'h3C, 1'b1, 8'h3C, "sel_high_same", "REQ_SEL_HIGH");
    
    // ============================================
    // [REQ_SEL_LOW] Tests
    // ============================================
    
    // Test sel_low: basic selection of in0
    apply_test(8'hFF, 8'h00, 1'b0, 8'hFF, "sel_low_basic", "REQ_SEL_LOW");
    
    // Test sel_low_distinct_data: different data values
    apply_test(8'h55, 8'hAA, 1'b0, 8'h55, "sel_low_distinct", "REQ_SEL_LOW");
    
    // Test sel_low_same_data: same data on both inputs
    apply_test(8'h3C, 8'h3C, 1'b0, 8'h3C, "sel_low_same", "REQ_SEL_LOW");
    
    // ============================================
    // [REQ_DEFAULT_EQUAL_INPUTS] Tests
    // ============================================
    
    // Test default_sel_equal_inputs: sel=1'bx, equal inputs
    apply_test(8'hA5, 8'hA5, 1'bx, 8'hA5, "default_sel_x_equal", "REQ_DEFAULT_EQUAL_INPUTS");
    
    // Test default_sel_z_equal_inputs: sel=1'bz, equal inputs
    apply_test(8'h5A, 8'h5A, 1'bz, 8'h5A, "default_sel_z_equal", "REQ_DEFAULT_EQUAL_INPUTS");
    
    // Test default_sel_unknown_equal: sel=1'bx, equal inputs (redundant but explicit)
    apply_test(8'hFF, 8'hFF, 1'bx, 8'hFF, "default_sel_x_equal2", "REQ_DEFAULT_EQUAL_INPUTS");
    
    // ============================================
    // [REQ_DEFAULT_UNEQUAL_INPUTS] Tests
    // ============================================
    
    // Test default_sel_unequal_inputs: sel=1'bx, unequal inputs
    apply_test(8'h00, 8'hFF, 1'bx, {SIZE{1'bx}}, "default_sel_x_unequal", "REQ_DEFAULT_UNEQUAL_INPUTS");
    
    // Test default_sel_z_unequal_inputs: sel=1'bz, unequal inputs
    apply_test(8'hAA, 8'h55, 1'bz, {SIZE{1'bx}}, "default_sel_z_unequal", "REQ_DEFAULT_UNEQUAL_INPUTS");
    
    // Test default_sel_unknown_unequal: sel=1'bx, unequal inputs (redundant but explicit)
    apply_test(8'h0F, 8'hF0, 1'bx, {SIZE{1'bx}}, "default_sel_x_unequal2", "REQ_DEFAULT_UNEQUAL_INPUTS");
    
    // ============================================
    // Additional edge cases
    // ============================================
    
    // Test with all zeros
    apply_test(8'h00, 8'h00, 1'b1, 8'h00, "all_zeros_sel_high", "REQ_SEL_HIGH");
    apply_test(8'h00, 8'h00, 1'b0, 8'h00, "all_zeros_sel_low", "REQ_SEL_LOW");
    
    // Test with all ones
    apply_test(8'hFF, 8'hFF, 1'b1, 8'hFF, "all_ones_sel_high", "REQ_SEL_HIGH");
    apply_test(8'hFF, 8'hFF, 1'b0, 8'hFF, "all_ones_sel_low", "REQ_SEL_LOW");
    
    // Test with alternating patterns
    apply_test(8'hAA, 8'h55, 1'b1, 8'h55, "alternating_sel_high", "REQ_SEL_HIGH");
    apply_test(8'hAA, 8'h55, 1'b0, 8'hAA, "alternating_sel_low", "REQ_SEL_LOW");
    
    // Test with random-looking values
    apply_test(8'h3C, 8'hC3, 1'b1, 8'hC3, "random_sel_high", "REQ_SEL_HIGH");
    apply_test(8'h3C, 8'hC3, 1'b0, 8'h3C, "random_sel_low", "REQ_SEL_LOW");
    
    // Test default with equal inputs at boundaries
    apply_test(8'h00, 8'h00, 1'bx, 8'h00, "default_equal_zero", "REQ_DEFAULT_EQUAL_INPUTS");
    apply_test(8'hFF, 8'hFF, 1'bz, 8'hFF, "default_equal_ones", "REQ_DEFAULT_EQUAL_INPUTS");
    
    // Test default with unequal inputs at boundaries
    apply_test(8'h00, 8'h01, 1'bx, {SIZE{1'bx}}, "default_unequal_lsb", "REQ_DEFAULT_UNEQUAL_INPUTS");
    apply_test(8'hFE, 8'hFF, 1'bz, {SIZE{1'bx}}, "default_unequal_msb", "REQ_DEFAULT_UNEQUAL_INPUTS");
    
    // ============================================
    // Test with different SIZE parameter (optional)
    // ============================================
    // Note: We're using SIZE=8 for all tests above.
    // The parameter is tested implicitly through the DUT instantiation.
    
    // All tests passed
    $display("ALL TESTS PASSED");
    $display("Total tests executed: %0d", test_count);
    $finish;
  end

endmodule
