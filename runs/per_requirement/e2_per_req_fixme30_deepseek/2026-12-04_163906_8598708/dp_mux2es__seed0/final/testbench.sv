`timescale 1ns/1ps

// ===== Requirement Group: REQ_SEL_HIGH =====
module tb_REQ_SEL_HIGH;
    reg __req_done = 1'b0;
    // Parameters
    localparam int WIDTH = 8;
    
    // DUT signals
    logic [WIDTH-1:0] in0;
    logic [WIDTH-1:0] in1;
    logic             sel;
    logic [WIDTH-1:0] dout;
    
    // Expected output
    logic [WIDTH-1:0] expected_dout;
    
    // DUT instantiation
    dp_mux2es #(.SIZE(WIDTH)) dut (
        .dout (dout),
        .in0  (in0),
        .in1  (in1),
        .sel  (sel)
    );
    
    // Task to check output
    task automatic check_output(input string scenario);
        if (dout !== expected_dout) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_HIGH] %s - dout = %h, expected = %h (sel=%b, in0=%h, in1=%h)", 
                   scenario, dout, expected_dout, sel, in0, in1); end
        end
    endtask
    
    // Task to apply stimulus and check
    task automatic apply_and_check(
        input logic [WIDTH-1:0] a,
        input logic [WIDTH-1:0] b,
        input logic             s,
        input string            scenario
    );
        begin
            in0 = a;
            in1 = b;
            sel = s;
            #1; // Allow combinational logic to settle
            
            // Compute expected value
            if (s === 1'b1) begin
                expected_dout = b;
            end else begin
                expected_dout = a;
            end
            
            check_output(scenario);
        end
    endtask
    
    // Initial block for test sequence
    initial begin
        // Test 1: sel_high - basic selection with sel=1
        $display("Running test: sel_high");
        apply_and_check(8'h00, 8'hFF, 1'b1, "sel_high");
        
        // Test 2: sel_high_distinct_data - different data values
        $display("Running test: sel_high_distinct_data");
        apply_and_check(8'hAA, 8'h55, 1'b1, "sel_high_distinct_data");
        apply_and_check(8'hF0, 8'h0F, 1'b1, "sel_high_distinct_data");
        apply_and_check(8'h12, 8'h34, 1'b1, "sel_high_distinct_data");
        
        // Test 3: sel_high_same_data - identical data values
        $display("Running test: sel_high_same_data");
        apply_and_check(8'hAB, 8'hAB, 1'b1, "sel_high_same_data");
        apply_and_check(8'h00, 8'h00, 1'b1, "sel_high_same_data");
        apply_and_check(8'hFF, 8'hFF, 1'b1, "sel_high_same_data");
        
        // Additional edge cases with sel=1
        $display("Running additional edge cases");
        // All zeros
        apply_and_check(8'h00, 8'h00, 1'b1, "all_zeros");
        // All ones
        apply_and_check(8'hFF, 8'hFF, 1'b1, "all_ones");
        // Alternating patterns
        apply_and_check(8'h55, 8'hAA, 1'b1, "alternating_patterns");
        // Random values
        apply_and_check(8'h3C, 8'hC3, 1'b1, "random_values");
        
        // Verify that sel=0 still works correctly (sanity check)
        $display("Running sanity check with sel=0");
        apply_and_check(8'hDE, 8'hAD, 1'b0, "sanity_sel0");
        
        // All tests passed
        $display("PASS: [REQ_SEL_HIGH]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_SEL_LOW =====
module tb_REQ_SEL_LOW;
    reg __req_done = 1'b0;
    // DUT parameters
    parameter SIZE = 8;
    
    // DUT signals
    logic [SIZE-1:0] in0, in1, dout;
    logic sel;
    
    // Testbench control
    int test_count = 0;
    
    // Instantiate DUT
    dp_mux2es #(.SIZE(SIZE)) dut (
        .dout(dout),
        .in0(in0),
        .in1(in1),
        .sel(sel)
    );
    
    // Task to check output
    task check_output(input [SIZE-1:0] expected, input string scenario);
        begin
            test_count++;
            #1; // Allow combinational logic to settle
            if (dout !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_LOW] %s: Expected %0h, got %0h", scenario, expected, dout); end
            end
        end
    endtask
    
    // Task to run a test scenario
    task run_test(input [SIZE-1:0] a, input [SIZE-1:0] b, input string scenario);
        begin
            in0 = a;
            in1 = b;
            sel = 1'b0;
            #1; // Apply stimulus
            check_output(a, scenario);
        end
    endtask
    
    initial begin
        // Test 1: sel_low - basic selection with distinct data
        run_test(8'hA5, 8'h5A, "sel_low_distinct_data");
        
        // Test 2: sel_low - same data on both inputs
        run_test(8'h3C, 8'h3C, "sel_low_same_data");
        
        // Test 3: sel_low - boundary values
        run_test(8'h00, 8'hFF, "sel_low_zero");
        run_test(8'hFF, 8'h00, "sel_low_max");
        
        // Test 4: sel_low - random patterns
        run_test(8'h12, 8'h34, "sel_low_pattern1");
        run_test(8'hAB, 8'hCD, "sel_low_pattern2");
        
        // Test 5: sel_low - verify in1 doesn't affect output
        in0 = 8'h55;
        in1 = 8'hAA;
        sel = 1'b0;
        #1;
        check_output(8'h55, "sel_low_in1_ignored");
        
        // Test 6: sel_low - verify output remains stable
        in0 = 8'h77;
        in1 = 8'h88;
        sel = 1'b0;
        #1;
        check_output(8'h77, "sel_low_stable1");
        #5;
        check_output(8'h77, "sel_low_stable2");
        
        // Test 7: sel_low - all zeros
        run_test(8'h00, 8'h00, "sel_low_all_zero");
        
        // Test 8: sel_low - all ones
        run_test(8'hFF, 8'hFF, "sel_low_all_one");
        
        // Test 9: sel_low - alternating patterns
        run_test(8'hAA, 8'h55, "sel_low_alternating1");
        run_test(8'h55, 8'hAA, "sel_low_alternating2");
        
        // Test 10: sel_low - verify with different data widths
        // (using same SIZE parameter, but testing various values)
        run_test(8'h01, 8'h10, "sel_low_bit0");
        run_test(8'h80, 8'h08, "sel_low_bit7");
        
        // All tests passed
        $display("PASS: [REQ_SEL_LOW]");
        begin __req_done = 1'b1; wait (!__req_done); end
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
  
  // Test task to check default case with equal inputs
  task check_default_equal(input [SIZE-1:0] test_in, input logic test_sel, input string scenario);
    begin
      in0 = test_in;
      in1 = test_in;
      sel = test_sel;
      #1; // Allow combinational logic to settle
      
      if (dout !== test_in) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] %s: Expected dout = %h, got %h (in0=in1=%h, sel=%b)", 
               scenario, test_in, dout, test_in, test_sel); end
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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] sel=0 sanity check: Expected 8'h11, got %h", dout); end
    end
    
    sel = 1'b1;
    #1;
    if (dout !== 8'h22) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] sel=1 sanity check: Expected 8'h22, got %h", dout); end
    end
    
    // Test 5: Verify default case with equal inputs and x/z on inputs
    in0 = 8'b1010_1010;
    in1 = 8'b1010_1010;
    sel = 1'bx;
    #1;
    if (dout !== 8'b1010_1010) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] default with equal inputs: Expected %h, got %h", 
             8'b1010_1010, dout); end
    end
    
    // Test 6: Verify default case with equal inputs and z on inputs
    in0 = 8'b0101_0101;
    in1 = 8'b0101_0101;
    sel = 1'bz;
    #1;
    if (dout !== 8'b0101_0101) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] default with z sel: Expected %h, got %h", 
             8'b0101_0101, dout); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_DEFAULT_UNEQUAL_INPUTS =====
module tb_REQ_DEFAULT_UNEQUAL_INPUTS;
    reg __req_done = 1'b0;
    // DUT parameters
    parameter SIZE = 4;
    
    // DUT signals
    logic [SIZE-1:0] in0;
    logic [SIZE-1:0] in1;
    logic sel;
    logic [SIZE-1:0] dout;
    
    // Testbench control
    int test_count = 0;
    
    // Instantiate DUT
    dp_mux2es #(.SIZE(SIZE)) dut (
        .dout(dout),
        .in0(in0),
        .in1(in1),
        .sel(sel)
    );
    
    // Task to check output
    task check_output;
        input [SIZE-1:0] expected;
        input string test_name;
        begin
            test_count++;
            if (dout !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] %s - Expected %h, got %h", 
                       test_name, expected, dout); end
            end
        end
    endtask
    
    // Task to check x output
    task check_x_output;
        input string test_name;
        logic [SIZE-1:0] expected_x;
        begin
            expected_x = {SIZE{1'bx}};
            test_count++;
            if (dout !== expected_x) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] %s - Expected all x's, got %h", 
                       test_name, dout); end
            end
        end
    endtask
    
    // Test scenario: default_sel_unequal_inputs
    // sel = 2'b10 (undefined for 1-bit sel, but we test with 2-bit value)
    // Note: sel is 1-bit, so we can only test 0, 1, x, z
    // For 1-bit sel, undefined states are x and z
    task test_default_sel_unequal_inputs;
        begin
            // Test with sel = 1'bx
            in0 = 4'b1010;
            in1 = 4'b0101;
            sel = 1'bx;
            #10;
            check_x_output("default_sel_unequal_inputs (sel=x)");
            
            // Test with sel = 1'bz
            in0 = 4'b1100;
            in1 = 4'b0011;
            sel = 1'bz;
            #10;
            check_x_output("default_sel_unequal_inputs (sel=z)");
        end
    endtask
    
    // Test scenario: default_sel_x_unequal_inputs
    task test_default_sel_x_unequal_inputs;
        begin
            // Test with sel = 1'bx and various unequal inputs
            in0 = 4'b0000;
            in1 = 4'b1111;
            sel = 1'bx;
            #10;
            check_x_output("default_sel_x_unequal_inputs (0 vs F)");
            
            in0 = 4'b1010;
            in1 = 4'b0101;
            sel = 1'bx;
            #10;
            check_x_output("default_sel_x_unequal_inputs (A vs 5)");
            
            in0 = 4'b1110;
            in1 = 4'b0001;
            sel = 1'bx;
            #10;
            check_x_output("default_sel_x_unequal_inputs (E vs 1)");
        end
    endtask
    
    // Test scenario: default_sel_z_unequal_inputs
    task test_default_sel_z_unequal_inputs;
        begin
            // Test with sel = 1'bz and various unequal inputs
            in0 = 4'b0011;
            in1 = 4'b1100;
            sel = 1'bz;
            #10;
            check_x_output("default_sel_z_unequal_inputs (3 vs C)");
            
            in0 = 4'b0101;
            in1 = 4'b1010;
            sel = 1'bz;
            #10;
            check_x_output("default_sel_z_unequal_inputs (5 vs A)");
            
            in0 = 4'b1001;
            in1 = 4'b0110;
            sel = 1'bz;
            #10;
            check_x_output("default_sel_z_unequal_inputs (9 vs 6)");
        end
    endtask
    
    // Additional edge cases
    task test_edge_cases;
        begin
            // Test with all possible unequal input combinations for SIZE=4
            // Using sel = x
            for (int i = 0; i < 16; i++) begin
                for (int j = 0; j < 16; j++) begin
                    if (i != j) begin
                        in0 = i;
                        in1 = j;
                        sel = 1'bx;
                        #1;
                        check_x_output($sformatf("edge_case_x_%0d_%0d", i, j));
                    end
                end
            end
            
            // Test with all possible unequal input combinations for SIZE=4
            // Using sel = z
            for (int i = 0; i < 16; i++) begin
                for (int j = 0; j < 16; j++) begin
                    if (i != j) begin
                        in0 = i;
                        in1 = j;
                        sel = 1'bz;
                        #1;
                        check_x_output($sformatf("edge_case_z_%0d_%0d", i, j));
                    end
                end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_DEFAULT_UNEQUAL_INPUTS tests...");
        
        // Run all test scenarios
        test_default_sel_unequal_inputs();
        test_default_sel_x_unequal_inputs();
        test_default_sel_z_unequal_inputs();
        test_edge_cases();
        
        // All tests passed
        $display("PASS: [REQ_DEFAULT_UNEQUAL_INPUTS]");
        $display("Total checks performed: %0d", test_count);
        begin __req_done = 1'b1; wait (!__req_done); end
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
