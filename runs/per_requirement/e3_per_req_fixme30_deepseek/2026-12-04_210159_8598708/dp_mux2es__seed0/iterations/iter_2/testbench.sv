`timescale 1ns/1ps

// ===== Requirement Group: REQ_SEL_LOW =====
module tb_REQ_SEL_LOW;
    reg __req_done = 1'b0;
    // Parameters
    localparam WIDTH = 8;
    
    // DUT signals
    logic [WIDTH-1:0] in0;
    logic [WIDTH-1:0] in1;
    logic sel;
    logic [WIDTH-1:0] dout;
    
    // Expected output
    logic [WIDTH-1:0] expected_dout;
    
    // DUT instantiation
    dp_mux2es #(.SIZE(WIDTH)) dut (
        .dout(dout),
        .in0(in0),
        .in1(in1),
        .sel(sel)
    );
    
    // Task to check output
    task automatic check_output(input [WIDTH-1:0] expected, input string scenario);
        begin
            #1; // Small delay for combinational logic to settle
            if (dout !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_LOW] %s: Expected dout=0x%0h, got 0x%0h (in0=0x%0h, in1=0x%0h, sel=%b)", 
                       scenario, expected, dout, in0, in1, sel); end
            end
        end
    endtask
    
    // Test stimulus
    initial begin
        // Initialize signals
        in0 = '0;
        in1 = '0;
        sel = 1'b0;
        
        // Wait for initialization
        #10;
        
        // Test 1: sel_low - Basic selection with sel=0
        $display("  Testing sel_low: basic selection");
        in0 = 8'hA5;
        in1 = 8'h5A;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low basic");
        
        // Test 2: sel_low_distinct_data - Different data values
        $display("  Testing sel_low_distinct_data: distinct data");
        in0 = 8'hFF;
        in1 = 8'h00;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_distinct_data");
        
        // Test 3: sel_low_distinct_data - Another distinct data pattern
        in0 = 8'h12;
        in1 = 8'h34;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_distinct_data pattern2");
        
        // Test 4: sel_low_same_data - Same data on both inputs
        $display("  Testing sel_low_same_data: same data");
        in0 = 8'hAB;
        in1 = 8'hAB;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_same_data");
        
        // Test 5: sel_low_same_data - All zeros
        in0 = 8'h00;
        in1 = 8'h00;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_same_data zeros");
        
        // Test 6: sel_low_same_data - All ones
        in0 = 8'hFF;
        in1 = 8'hFF;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_same_data ones");
        
        // Test 7: sel_low - Boundary values
        $display("  Testing sel_low: boundary values");
        in0 = 8'h01;
        in1 = 8'hFE;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low boundary 1");
        
        in0 = 8'h80;
        in1 = 8'h7F;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low boundary 2");
        
        // Test 8: sel_low - Random patterns
        $display("  Testing sel_low: random patterns");
        for (int i = 0; i < 10; i++) begin
            in0 = $urandom;
            in1 = $urandom;
            sel = 1'b0;
            expected_dout = in0;
            check_output(expected_dout, $sformatf("sel_low random %0d", i));
        end
        
        // Test 9: Verify sel=0 always selects in0 regardless of in1
        $display("  Testing sel_low: in0 selection independence");
        for (int i = 0; i < 5; i++) begin
            in0 = $urandom;
            in1 = ~in0; // Ensure different values
            sel = 1'b0;
            expected_dout = in0;
            check_output(expected_dout, $sformatf("sel_low independence %0d", i));
        end
        
        // Test 10: Verify output tracks in0 changes while sel=0
        $display("  Testing sel_low: output tracking");
        in0 = 8'h11;
        in1 = 8'h22;
        sel = 1'b0;
        #1;
        check_output(in0, "sel_low tracking initial");
        
        in0 = 8'h33;
        #1;
        check_output(in0, "sel_low tracking update1");
        
        in0 = 8'h44;
        #1;
        check_output(in0, "sel_low tracking update2");
        
        // Test 11: Verify output is stable when inputs don't change
        $display("  Testing sel_low: output stability");
        in0 = 8'h55;
        in1 = 8'h66;
        sel = 1'b0;
        #1;
        check_output(in0, "sel_low stability");
        #5;
        check_output(in0, "sel_low stability after delay");
        
        // All tests passed
        $display("PASS: [REQ_SEL_LOW]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Monitor for debugging (optional)
    initial begin
        $monitor("Time=%0t sel=%b in0=0x%0h in1=0x%0h dout=0x%0h", 
                 $time, sel, in0, in1, dout);
    end

endmodule

// ===== Requirement Group: REQ_DEFAULT_EQUAL_INPUTS =====
module tb_REQ_DEFAULT_EQUAL_INPUTS;
    reg __req_done = 1'b0;
    parameter SIZE = 8;
    
    logic [SIZE-1:0] in0, in1;
    logic sel;
    logic [SIZE-1:0] dout;
    
    // DUT instantiation
    dp_mux2es #(.SIZE(SIZE)) dut (
        .dout(dout),
        .in0(in0),
        .in1(in1),
        .sel(sel)
    );
    
    // Task to check output
    task check_output(input logic [SIZE-1:0] expected, input string scenario);
        if (dout !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] %s: Expected %0h, got %0h", scenario, expected, dout); end
        end
    endtask
    
    // Task to run a test scenario
    task run_test(input logic [SIZE-1:0] test_in0, input logic [SIZE-1:0] test_in1, input logic test_sel, input string scenario);
        begin
            in0 = test_in0;
            in1 = test_in1;
            sel = test_sel;
            #10; // Allow combinational logic to settle
            check_output(test_in0, scenario);
        end
    endtask
    
    initial begin
        // Test 1: default_sel_equal_inputs - sel = 2'b10 (undefined state)
        run_test(8'hA5, 8'hA5, 1'b1, "default_sel_equal_inputs_sel_1");
        // Note: sel is 1-bit, so 1'b1 is a valid state. For undefined states, we use x and z.
        
        // Test 2: default_sel_x_equal_inputs - sel = 1'bx
        run_test(8'h3C, 8'h3C, 1'bx, "default_sel_x_equal_inputs");
        
        // Test 3: default_sel_z_equal_inputs - sel = 1'bz
        run_test(8'hF0, 8'hF0, 1'bz, "default_sel_z_equal_inputs");
        
        // Additional test with different equal values
        run_test(8'h00, 8'h00, 1'bx, "default_sel_x_equal_inputs_zero");
        run_test(8'hFF, 8'hFF, 1'bz, "default_sel_z_equal_inputs_max");
        
        // Test with all bits set
        run_test(8'hAA, 8'hAA, 1'bx, "default_sel_x_equal_inputs_aa");
        
        $display("PASS: [REQ_DEFAULT_EQUAL_INPUTS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_DEFAULT_UNEQUAL_INPUTS =====
module tb_REQ_DEFAULT_UNEQUAL_INPUTS;
    reg __req_done = 1'b0;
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] %s: dout = %h, expected %h", scenario, dout, expected); end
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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] equal_inputs_with_x_sel: dout = %h, expected %h", dout, 8'h55); end
    end
    
    // Test 5: Verify normal operation still works (sel=0 selects in0)
    in0 = 8'hAA;
    in1 = 8'hBB;
    sel = 1'b0;
    #1;
    if (dout !== 8'hAA) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] sel0_normal: dout = %h, expected %h", dout, 8'hAA); end
    end
    
    // Test 6: Verify normal operation still works (sel=1 selects in1)
    in0 = 8'hAA;
    in1 = 8'hBB;
    sel = 1'b1;
    #1;
    if (dout !== 8'hBB) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] sel1_normal: dout = %h, expected %h", dout, 8'hBB); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
endmodule

// ===== Combined Top-Level Runner =====
module dp_mux2es_combined_tb;
    tb_REQ_SEL_LOW u_REQ_SEL_LOW();
    tb_REQ_DEFAULT_EQUAL_INPUTS u_REQ_DEFAULT_EQUAL_INPUTS();
    tb_REQ_DEFAULT_UNEQUAL_INPUTS u_REQ_DEFAULT_UNEQUAL_INPUTS();

    initial begin
        wait (u_REQ_SEL_LOW.__req_done && u_REQ_DEFAULT_EQUAL_INPUTS.__req_done && u_REQ_DEFAULT_UNEQUAL_INPUTS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
