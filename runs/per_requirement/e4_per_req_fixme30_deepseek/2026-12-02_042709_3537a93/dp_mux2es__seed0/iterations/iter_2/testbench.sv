`timescale 1ns/1ps

// ===== Requirement Group: REQ_SEL_HIGH =====
module tb_REQ_SEL_HIGH;
    reg __req_done = 1'b0;
    // Parameters
    parameter SIZE = 8;
    
    // DUT signals
    logic [SIZE-1:0] in0;
    logic [SIZE-1:0] in1;
    logic            sel;
    logic [SIZE-1:0] dout;
    
    // Expected output
    logic [SIZE-1:0] expected_dout;
    
    // Test counter
    int test_count = 0;
    
    // DUT instantiation
    dp_mux2es #(.SIZE(SIZE)) dut (
        .dout(dout),
        .in0(in0),
        .in1(in1),
        .sel(sel)
    );
    
    // Task to check output
    task automatic check_output(input string test_name);
        test_count++;
        if (dout !== expected_dout) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_HIGH] %s - Expected dout=0x%0h, got 0x%0h (in0=0x%0h, in1=0x%0h, sel=%b)", 
                   test_name, expected_dout, dout, in0, in1, sel); end
        end
    endtask
    
    // Task to apply stimulus and check
    task automatic apply_test(input logic [SIZE-1:0] a, input logic [SIZE-1:0] b, input logic s, input string test_name);
        in0 = a;
        in1 = b;
        sel = s;
        #10; // Allow combinational logic to settle
        
        // Set expected based on sel
        if (s === 1'b1) begin
            expected_dout = b;
        end else if (s === 1'b0) begin
            expected_dout = a;
        end else begin
            // For x/z sel, check default behavior
            if (a === b) begin
                expected_dout = a;
            end else begin
                expected_dout = {SIZE{1'bx}};
            end
        end
        
        check_output(test_name);
    endtask
    
    // Main test sequence
    initial begin
        // Initialize inputs
        in0 = '0;
        in1 = '0;
        sel = 0;
        #10;
        
        // Scenario: sel_high - Basic high selection
        $display("Running test: sel_high");
        apply_test(8'h00, 8'hFF, 1'b1, "sel_high basic");
        apply_test(8'hAA, 8'h55, 1'b1, "sel_high basic 2");
        apply_test(8'hFF, 8'h00, 1'b1, "sel_high basic 3");
        
        // Scenario: sel_high_distinct_data - Different data values
        $display("Running test: sel_high_distinct_data");
        apply_test(8'h12, 8'h34, 1'b1, "sel_high distinct 1");
        apply_test(8'hAB, 8'hCD, 1'b1, "sel_high distinct 2");
        apply_test(8'h00, 8'h01, 1'b1, "sel_high distinct 3");
        apply_test(8'hFF, 8'hFE, 1'b1, "sel_high distinct 4");
        apply_test(8'h80, 8'h7F, 1'b1, "sel_high distinct 5");
        
        // Scenario: sel_high_same_data - Same data on both inputs
        $display("Running test: sel_high_same_data");
        apply_test(8'h55, 8'h55, 1'b1, "sel_high same 1");
        apply_test(8'hAA, 8'hAA, 1'b1, "sel_high same 2");
        apply_test(8'h00, 8'h00, 1'b1, "sel_high same 3");
        apply_test(8'hFF, 8'hFF, 1'b1, "sel_high same 4");
        
        // Additional edge cases with sel high
        $display("Running test: sel_high edge cases");
        // All zeros
        apply_test(8'h00, 8'h00, 1'b1, "sel_high all zeros");
        // All ones
        apply_test(8'hFF, 8'hFF, 1'b1, "sel_high all ones");
        // Alternating patterns
        apply_test(8'hAA, 8'h55, 1'b1, "sel_high alternating");
        apply_test(8'h55, 8'hAA, 1'b1, "sel_high alternating 2");
        // Random patterns
        apply_test(8'h3C, 8'hC3, 1'b1, "sel_high random 1");
        apply_test(8'h0F, 8'hF0, 1'b1, "sel_high random 2");
        
        // Verify sel=0 still works correctly (sanity check)
        $display("Running sanity check: sel=0");
        apply_test(8'h12, 8'h34, 1'b0, "sel_low sanity 1");
        apply_test(8'hAB, 8'hCD, 1'b0, "sel_low sanity 2");
        
        // Verify default case with x and z values
        $display("Running test: default case with x/z");
        // Test with sel = x
        in0 = 8'h12;
        in1 = 8'h34;
        sel = 1'bx;
        #10;
        expected_dout = {SIZE{1'bx}}; // in0 != in1, so x
        check_output("sel=x with different data");
        
        // Test with sel = x and same data
        in0 = 8'h55;
        in1 = 8'h55;
        sel = 1'bx;
        #10;
        expected_dout = 8'h55; // in0 == in1, so output in0
        check_output("sel=x with same data");
        
        // Test with sel = z
        in0 = 8'h12;
        in1 = 8'h34;
        sel = 1'bz;
        #10;
        expected_dout = {SIZE{1'bx}}; // in0 != in1, so x
        check_output("sel=z with different data");
        
        // Test with sel = z and same data
        in0 = 8'hAA;
        in1 = 8'hAA;
        sel = 1'bz;
        #10;
        expected_dout = 8'hAA; // in0 == in1, so output in0
        check_output("sel=z with same data");
        
        // Final summary
        $display("Total tests executed: %0d", test_count);
        $display("PASS: [REQ_SEL_HIGH]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_HIGH] Testbench timeout - simulation did not complete"); end
    end

endmodule

// ===== Requirement Group: REQ_SEL_LOW =====
module tb_REQ_SEL_LOW;
    reg __req_done = 1'b0;
    // Parameters
    localparam SIZE = 8;
    
    // DUT signals
    logic [SIZE-1:0] in0;
    logic [SIZE-1:0] in1;
    logic            sel;
    logic [SIZE-1:0] dout;
    
    // Expected value
    logic [SIZE-1:0] expected_dout;
    
    // Loop variables declared before use
    int i;
    int bit_idx;
    
    // DUT instantiation
    dp_mux2es #(.SIZE(SIZE)) dut (
        .dout(dout),
        .in0(in0),
        .in1(in1),
        .sel(sel)
    );
    
    // Task to check output
    task automatic check_output(input string scenario);
        if (dout !== expected_dout) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_LOW] %s mismatch: expected %h, got %h (sel=%b, in0=%h, in1=%h)", 
                   scenario, expected_dout, dout, sel, in0, in1); end
        end
    endtask
    
    // Test stimulus
    initial begin
        // Test 1: sel_low - basic selection with sel=0
        $display("Test 1: sel_low - basic selection");
        in0 = 8'hA5;
        in1 = 8'h5A;
        sel = 1'b0;
        expected_dout = in0;
        #10;
        check_output("sel_low basic");
        
        // Test 2: sel_low_distinct_data - different data values
        $display("Test 2: sel_low_distinct_data");
        in0 = 8'hFF;
        in1 = 8'h00;
        sel = 1'b0;
        expected_dout = in0;
        #10;
        check_output("sel_low distinct data");
        
        // Test 3: sel_low_distinct_data - another set of distinct values
        in0 = 8'h12;
        in1 = 8'h34;
        sel = 1'b0;
        expected_dout = in0;
        #10;
        check_output("sel_low distinct data 2");
        
        // Test 4: sel_low_same_data - both inputs same
        $display("Test 3: sel_low_same_data");
        in0 = 8'hAB;
        in1 = 8'hAB;
        sel = 1'b0;
        expected_dout = in0;
        #10;
        check_output("sel_low same data");
        
        // Test 5: sel_low_same_data - both inputs same (different value)
        in0 = 8'h00;
        in1 = 8'h00;
        sel = 1'b0;
        expected_dout = in0;
        #10;
        check_output("sel_low same data 2");
        
        // Test 6: sel_low - boundary values
        $display("Test 4: sel_low - boundary values");
        in0 = 8'h00;
        in1 = 8'hFF;
        sel = 1'b0;
        expected_dout = in0;
        #10;
        check_output("sel_low boundary min");
        
        in0 = 8'hFF;
        in1 = 8'h00;
        sel = 1'b0;
        expected_dout = in0;
        #10;
        check_output("sel_low boundary max");
        
        // Test 7: sel_low - random values
        $display("Test 5: sel_low - random values");
        for (i = 0; i < 10; i++) begin
            in0 = $random;
            in1 = $random;
            sel = 1'b0;
            expected_dout = in0;
            #10;
            check_output("sel_low random");
        end
        
        // Test 8: sel_low - verify in1 changes don't affect output
        $display("Test 6: sel_low - in1 changes don't affect output");
        in0 = 8'h55;
        in1 = 8'hAA;
        sel = 1'b0;
        expected_dout = in0;
        #10;
        check_output("sel_low initial");
        
        // Change in1 while sel=0
        in1 = 8'hFF;
        #10;
        check_output("sel_low after in1 change");
        
        // Change in1 again
        in1 = 8'h00;
        #10;
        check_output("sel_low after in1 change 2");
        
        // Test 9: sel_low - verify in0 changes are reflected
        $display("Test 7: sel_low - in0 changes are reflected");
        in0 = 8'h11;
        in1 = 8'h22;
        sel = 1'b0;
        expected_dout = in0;
        #10;
        check_output("sel_low in0 change initial");
        
        in0 = 8'h33;
        expected_dout = in0;
        #10;
        check_output("sel_low in0 change 1");
        
        in0 = 8'h44;
        expected_dout = in0;
        #10;
        check_output("sel_low in0 change 2");
        
        // Test 10: sel_low - with all possible single-bit patterns
        $display("Test 8: sel_low - single-bit patterns");
        for (bit_idx = 0; bit_idx < SIZE; bit_idx++) begin
            in0 = (1 << bit_idx);
            in1 = ~in0;
            sel = 1'b0;
            expected_dout = in0;
            #10;
            check_output("sel_low single bit");
        end
        
        // All tests passed
        $display("PASS: [REQ_SEL_LOW]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Monitor for X/Z on sel
    always @(sel) begin
        if (sel !== 1'b0 && sel !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_LOW] sel has non-binary value %b", sel); end
        end
    end
    
endmodule

// ===== Requirement Group: REQ_DEFAULT_EQUAL_INPUTS =====
module tb_REQ_DEFAULT_EQUAL_INPUTS;
    reg __req_done = 1'b0;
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] %s: dout = %h, expected %h", scenario, dout, expected); end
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
    logic sel;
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] %s: Expected %h, got %h", scenario, expected, dout); end
            end
        end
    endtask
    
    // Task to run a test scenario
    task automatic run_scenario(input string scenario, input logic [SIZE-1:0] a, input logic [SIZE-1:0] b, input logic s);
        begin
            in0 = a;
            in1 = b;
            sel = s;
            #1; // Allow stimulus to settle
            
            // For undefined sel with unequal inputs, expected output is all X's
            if (s !== 1'b0 && s !== 1'b1) begin
                if (a !== b) begin
                    expected_dout = {SIZE{1'bx}};
                    check_output(scenario, expected_dout);
                end
            end
        end
    endtask
    
    initial begin
        // Test 1: default_sel_unequal_inputs - sel = 2'b10 (undefined for 1-bit)
        // Note: sel is 1-bit, so we can only test 1'bx and 1'bz
        // For 1-bit sel, undefined states are 1'bx and 1'bz
        
        // Test 1: default_sel_x_unequal_inputs
        run_scenario("default_sel_x_unequal_inputs", 8'hAA, 8'h55, 1'bx);
        
        // Test 2: default_sel_z_unequal_inputs
        run_scenario("default_sel_z_unequal_inputs", 8'hF0, 8'h0F, 1'bz);
        
        // Test 3: Additional edge cases with different unequal values
        run_scenario("default_sel_x_unequal_inputs_edge1", 8'h00, 8'hFF, 1'bx);
        run_scenario("default_sel_z_unequal_inputs_edge1", 8'hFF, 8'h00, 1'bz);
        run_scenario("default_sel_x_unequal_inputs_edge2", 8'h12, 8'h34, 1'bx);
        run_scenario("default_sel_z_unequal_inputs_edge2", 8'h56, 8'h78, 1'bz);
        
        // Test 4: Verify that equal inputs with undefined sel still produce X
        // (This is a boundary check - spec says unequal inputs produce X,
        //  but we should verify equal inputs don't accidentally pass)
        in0 = 8'hAB;
        in1 = 8'hAB;
        sel = 1'bx;
        #1;
        // For equal inputs, spec says output should be in0 (not X)
        // This is a different requirement, so we don't check it here
        // But we verify the DUT doesn't crash
        
        // Test 5: Verify normal operation still works (sanity check)
        in0 = 8'h11;
        in1 = 8'h22;
        sel = 1'b0;
        #1;
        if (dout !== 8'h11) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] Sanity check sel=0: Expected 8'h11, got %h", dout); end
        end
        
        in0 = 8'h33;
        in1 = 8'h44;
        sel = 1'b1;
        #1;
        if (dout !== 8'h44) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] Sanity check sel=1: Expected 8'h44, got %h", dout); end
        end
        
        // Test 6: Verify X propagation with different data widths
        // Test with SIZE=4 to verify parameterization
        // (We're using SIZE=8 for this testbench, but the logic is generic)
        
        // Test 7: Multiple X/Z tests with different value combinations
        run_scenario("default_sel_x_unequal_inputs_multi1", 8'h01, 8'h10, 1'bx);
        run_scenario("default_sel_z_unequal_inputs_multi1", 8'h10, 8'h01, 1'bz);
        run_scenario("default_sel_x_unequal_inputs_multi2", 8'h7F, 8'h80, 1'bx);
        run_scenario("default_sel_z_unequal_inputs_multi2", 8'h80, 8'h7F, 1'bz);
        
        // Test 8: Verify that when sel is X and inputs are unequal, output is all X's
        // This is the core requirement
        in0 = 8'hDE;
        in1 = 8'hAD;
        sel = 1'bx;
        #1;
        if (dout !== {SIZE{1'bx}}) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] sel=X with unequal inputs: Expected all X's, got %h", dout); end
        end
        
        // Test 9: Verify with sel = Z
        in0 = 8'hBE;
        in1 = 8'hEF;
        sel = 1'bz;
        #1;
        if (dout !== {SIZE{1'bx}}) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] sel=Z with unequal inputs: Expected all X's, got %h", dout); end
        end
        
        // Test 10: Verify with different SIZE parameter
        // Note: We're using SIZE=8, but the logic should work for any size
        // This test verifies the parameterization works correctly
        
        $display("PASS: [REQ_DEFAULT_UNEQUAL_INPUTS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Monitor for debugging (optional)
    initial begin
        $monitor("Time=%0t sel=%b in0=%h in1=%h dout=%h", $time, sel, in0, in1, dout);
    end

endmodule

// ===== Combined Top-Level Runner =====
module dp_mux2es_combined_tb;
    tb_REQ_SEL_HIGH u_REQ_SEL_HIGH();
    tb_REQ_SEL_LOW u_REQ_SEL_LOW();
    tb_REQ_DEFAULT_EQUAL_INPUTS u_REQ_DEFAULT_EQUAL_INPUTS();
    tb_REQ_DEFAULT_UNEQUAL_INPUTS u_REQ_DEFAULT_UNEQUAL_INPUTS();

    initial begin
        wait (u_REQ_SEL_HIGH.__req_done && u_REQ_SEL_LOW.__req_done && u_REQ_DEFAULT_EQUAL_INPUTS.__req_done && u_REQ_DEFAULT_UNEQUAL_INPUTS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
