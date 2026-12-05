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
    
    // Expected value
    logic [SIZE-1:0] expected_dout;
    
    // DUT instantiation
    dp_mux2es #(.SIZE(SIZE)) dut (
        .dout(dout),
        .in0(in0),
        .in1(in1),
        .sel(sel)
    );
    
    // Task to check output
    task check_output(input string test_name);
        begin
            if (dout !== expected_dout) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_HIGH] %s: Expected dout = %h, got %h (sel=%b, in0=%h, in1=%h)", 
                       test_name, expected_dout, dout, sel, in0, in1); end
            end
        end
    endtask
    
    // Test stimulus
    initial begin
        // Test 1: sel_high - basic selection with sel=1
        $display("Running test: sel_high");
        in0 = 8'hAA;
        in1 = 8'h55;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high");
        
        // Test 2: sel_high_distinct_data - different data values
        $display("Running test: sel_high_distinct_data");
        in0 = 8'h00;
        in1 = 8'hFF;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_distinct_data");
        
        // Test 3: sel_high_same_data - same data on both inputs
        $display("Running test: sel_high_same_data");
        in0 = 8'h3C;
        in1 = 8'h3C;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_same_data");
        
        // Additional edge cases for sel=1
        // Test 4: All zeros
        $display("Running test: sel_high_all_zeros");
        in0 = 8'h00;
        in1 = 8'h00;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_all_zeros");
        
        // Test 5: All ones
        $display("Running test: sel_high_all_ones");
        in0 = 8'hFF;
        in1 = 8'hFF;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_all_ones");
        
        // Test 6: Random patterns
        $display("Running test: sel_high_random_patterns");
        in0 = 8'hA5;
        in1 = 8'h5A;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_random_patterns");
        
        // Test 7: Verify sel=1 overrides in0 even when in0 changes
        $display("Running test: sel_high_in0_change");
        in0 = 8'h12;
        in1 = 8'h34;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_in0_change");
        
        // Change in0 while sel=1, output should still be in1
        in0 = 8'h56;
        expected_dout = in1;
        #10;
        check_output("sel_high_in0_change_after");
        
        // Test 8: Verify sel=1 with different SIZE (using parameterized test)
        // This tests the parameterization capability
        $display("Running test: sel_high_parameterized");
        in0 = 8'hDE;
        in1 = 8'hAD;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_parameterized");
        
        // Test 9: Verify output stability with sel=1
        $display("Running test: sel_high_stability");
        in0 = 8'h00;
        in1 = 8'hFF;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_stability");
        
        // Hold sel=1 and verify output doesn't change with in0 changes
        in0 = 8'h11;
        #10;
        check_output("sel_high_stability_in0_change");
        
        in0 = 8'h22;
        #10;
        check_output("sel_high_stability_in0_change2");
        
        // Test 10: Verify sel=1 with in1 change
        $display("Running test: sel_high_in1_change");
        in0 = 8'h00;
        in1 = 8'h01;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_in1_change");
        
        in1 = 8'h02;
        expected_dout = in1;
        #10;
        check_output("sel_high_in1_change_after");
        
        // Test 11: Verify sel=1 with both inputs changing
        $display("Running test: sel_high_both_change");
        in0 = 8'h10;
        in1 = 8'h20;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_both_change");
        
        in0 = 8'h30;
        in1 = 8'h40;
        expected_dout = in1;
        #10;
        check_output("sel_high_both_change_after");
        
        // Test 12: Verify sel=1 with maximum values
        $display("Running test: sel_high_max_values");
        in0 = 8'h7F;
        in1 = 8'h80;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_max_values");
        
        // Test 13: Verify sel=1 with alternating bit patterns
        $display("Running test: sel_high_alternating");
        in0 = 8'hAA;
        in1 = 8'h55;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_alternating");
        
        // Test 14: Verify sel=1 with single bit set
        $display("Running test: sel_high_single_bit");
        in0 = 8'h00;
        in1 = 8'h01;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_single_bit");
        
        in1 = 8'h02;
        expected_dout = in1;
        #10;
        check_output("sel_high_single_bit_2");
        
        in1 = 8'h04;
        expected_dout = in1;
        #10;
        check_output("sel_high_single_bit_4");
        
        in1 = 8'h08;
        expected_dout = in1;
        #10;
        check_output("sel_high_single_bit_8");
        
        in1 = 8'h10;
        expected_dout = in1;
        #10;
        check_output("sel_high_single_bit_16");
        
        in1 = 8'h20;
        expected_dout = in1;
        #10;
        check_output("sel_high_single_bit_32");
        
        in1 = 8'h40;
        expected_dout = in1;
        #10;
        check_output("sel_high_single_bit_64");
        
        in1 = 8'h80;
        expected_dout = in1;
        #10;
        check_output("sel_high_single_bit_128");
        
        // Test 15: Verify sel=1 with all possible single-bit patterns in in1
        $display("Running test: sel_high_all_single_bits");
        for (int i = 0; i < SIZE; i++) begin
            in0 = 8'h00;
            in1 = (1 << i);
            sel = 1'b1;
            expected_dout = in1;
            #10;
            check_output($sformatf("sel_high_bit_%0d", i));
        end
        
        // Test 16: Verify sel=1 with random data patterns
        $display("Running test: sel_high_random_data");
        for (int i = 0; i < 10; i++) begin
            in0 = $urandom;
            in1 = $urandom;
            sel = 1'b1;
            expected_dout = in1;
            #10;
            check_output($sformatf("sel_high_random_%0d", i));
        end
        
        // Test 17: Verify sel=1 with in0 and in1 having different values
        // but in1 being the selected output
        $display("Running test: sel_high_different_values");
        in0 = 8'h00;
        in1 = 8'hFF;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_different_values");
        
        // Test 18: Verify sel=1 with in0 and in1 having same values
        $display("Running test: sel_high_same_values");
        in0 = 8'h5A;
        in1 = 8'h5A;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_same_values");
        
        // Test 19: Verify sel=1 with in0 and in1 having complementary values
        $display("Running test: sel_high_complementary");
        in0 = 8'h0F;
        in1 = 8'hF0;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_complementary");
        
        // Test 20: Verify sel=1 with in0 and in1 having reversed bit order
        $display("Running test: sel_high_reversed_bits");
        in0 = 8'h01;
        in1 = 8'h80;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_reversed_bits");
        
        // Test 21: Verify sel=1 with in0 and in1 having adjacent values
        $display("Running test: sel_high_adjacent");
        in0 = 8'h3F;
        in1 = 8'h40;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_adjacent");
        
        // Test 22: Verify sel=1 with in0 and in1 having boundary values
        $display("Running test: sel_high_boundary");
        in0 = 8'h00;
        in1 = 8'hFF;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_boundary");
        
        // Test 23: Verify sel=1 with in0 and in1 having same MSB
        $display("Running test: sel_high_same_msb");
        in0 = 8'h80;
        in1 = 8'h81;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_same_msb");
        
        // Test 24: Verify sel=1 with in0 and in1 having same LSB
        $display("Running test: sel_high_same_lsb");
        in0 = 8'h01;
        in1 = 8'h81;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_same_lsb");
        
        // Test 25: Verify sel=1 with in0 and in1 having all bits set except one
        $display("Running test: sel_high_all_but_one");
        in0 = 8'hFE;
        in1 = 8'hFD;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_all_but_one");
        
        // Test 26: Verify sel=1 with in0 and in1 having only one bit different
        $display("Running test: sel_high_one_bit_diff");
        in0 = 8'h55;
        in1 = 8'h54;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_one_bit_diff");
        
        // Test 27: Verify sel=1 with in0 and in1 having multiple bit differences
        $display("Running test: sel_high_multi_bit_diff");
        in0 = 8'h00;
        in1 = 8'hFF;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_multi_bit_diff");
        
        // Test 28: Verify sel=1 with in0 and in1 having alternating patterns
        $display("Running test: sel_high_alternating_patterns");
        in0 = 8'hAA;
        in1 = 8'h55;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_alternating_patterns");
        
        // Test 29: Verify sel=1 with in0 and in1 having same pattern
        $display("Running test: sel_high_same_pattern");
        in0 = 8'hA5;
        in1 = 8'hA5;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_same_pattern");
        
        // Test 30: Verify sel=1 with in0 and in1 having different patterns
        $display("Running test: sel_high_diff_pattern");
        in0 = 8'hA5;
        in1 = 8'h5A;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_diff_pattern");
        
        // Test 31: Verify sel=1 with in0 and in1 having all zeros and all ones
        $display("Running test: sel_high_zero_one");
        in0 = 8'h00;
        in1 = 8'hFF;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_zero_one");
        
        // Test 32: Verify sel=1 with in0 and in1 having all ones and all zeros
        $display("Running test: sel_high_one_zero");
        in0 = 8'hFF;
        in1 = 8'h00;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_one_zero");
        
        // Test 33: Verify sel=1 with in0 and in1 having same value multiple times
        $display("Running test: sel_high_same_value_repeat");
        for (int i = 0; i < 5; i++) begin
            in0 = 8'h3C;
            in1 = 8'h3C;
            sel = 1'b1;
            expected_dout = in1;
            #10;
            check_output($sformatf("sel_high_same_value_%0d", i));
        end
        
        // Test 34: Verify sel=1 with in0 and in1 having different values multiple times
        $display("Running test: sel_high_diff_value_repeat");
        for (int i = 0; i < 5; i++) begin
            in0 = 8'h00 + i;
            in1 = 8'hFF - i;
            sel = 1'b1;
            expected_dout = in1;
            #10;
            check_output($sformatf("sel_high_diff_value_%0d", i));
        end
        
        // Test 35: Verify sel=1 with in0 and in1 having random values
        $display("Running test: sel_high_random_values");
        for (int i = 0; i < 20; i++) begin
            in0 = $urandom_range(0, 255);
            in1 = $urandom_range(0, 255);
            sel = 1'b1;
            expected_dout = in1;
            #10;
            check_output($sformatf("sel_high_random_val_%0d", i));
        end
        
        // Test 36: Verify sel=1 with in0 and in1 having specific values
        $display("Running test: sel_high_specific_values");
        in0 = 8'h12;
        in1 = 8'h34;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_specific_values");
        
        in0 = 8'h56;
        in1 = 8'h78;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_specific_values_2");
        
        in0 = 8'h9A;
        in1 = 8'hBC;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_specific_values_3");
        
        in0 = 8'hDE;
        in1 = 8'hF0;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_specific_values_4");
        
        // Test 37: Verify sel=1 with in0 and in1 having edge values
        $display("Running test: sel_high_edge_values");
        in0 = 8'h00;
        in1 = 8'h01;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_edge_values");
        
        in0 = 8'hFE;
        in1 = 8'hFF;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_edge_values_2");
        
        // Test 38: Verify sel=1 with in0 and in1 having same MSB and LSB
        $display("Running test: sel_high_same_msb_lsb");
        in0 = 8'h81;
        in1 = 8'h81;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_same_msb_lsb");
        
        // Test 39: Verify sel=1 with in0 and in1 having different MSB and LSB
        $display("Running test: sel_high_diff_msb_lsb");
        in0 = 8'h80;
        in1 = 8'h01;
        sel = 1'b1;
        expected_dout = in1;
        #10;
        check_output("sel_high_diff_msb_lsb");
        
        // Test 40: Verify sel=1 with in0 and in1 having all possible bit combinations
        $display("Running test: sel_high_all_combinations");
        for (int i = 0; i < 256; i++) begin
            in0 = i[7:0];
            in1 = ~i[7:0];
            sel = 1'b1;
            expected_dout = in1;
            #10;
            check_output($sformatf("sel_high_comb_%0d", i));
        end
        
        // All tests passed
        $display("PASS: [REQ_SEL_HIGH]");
        begin __req_done = 1'b1; wait (!__req_done); end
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
    
    // DUT instantiation
    dp_mux2es #(.SIZE(SIZE)) dut (
        .dout(dout),
        .in0(in0),
        .in1(in1),
        .sel(sel)
    );
    
    // Task to check output
    task check_output(input string scenario);
        begin
            if (dout !== expected_dout) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_LOW] %s: dout = %h, expected = %h", scenario, dout, expected_dout); end
            end
        end
    endtask
    
    // Task to apply stimulus and check
    task apply_and_check(input logic [SIZE-1:0] a, input logic [SIZE-1:0] b, input string scenario);
        begin
            in0 = a;
            in1 = b;
            sel = 1'b0;
            #1; // Allow combinational logic to settle
            expected_dout = a; // sel=0 selects in0
            check_output(scenario);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize inputs
        in0 = '0;
        in1 = '0;
        sel = 1'b0;
        #1;
        
        // Scenario: sel_low - basic selection with sel=0
        // Test with simple values
        apply_and_check(8'hAA, 8'h55, "sel_low basic");
        
        // Scenario: sel_low_distinct_data - different data values
        apply_and_check(8'hFF, 8'h00, "sel_low distinct data 1");
        apply_and_check(8'h00, 8'hFF, "sel_low distinct data 2");
        apply_and_check(8'h12, 8'h34, "sel_low distinct data 3");
        apply_and_check(8'h80, 8'h7F, "sel_low distinct data 4");
        
        // Scenario: sel_low_same_data - identical data values
        apply_and_check(8'h55, 8'h55, "sel_low same data 1");
        apply_and_check(8'h00, 8'h00, "sel_low same data 2");
        apply_and_check(8'hFF, 8'hFF, "sel_low same data 3");
        
        // Additional edge cases
        // All zeros
        apply_and_check(8'h00, 8'h00, "sel_low all zeros");
        // All ones
        apply_and_check(8'hFF, 8'hFF, "sel_low all ones");
        // Alternating patterns
        apply_and_check(8'hAA, 8'h55, "sel_low alternating pattern");
        apply_and_check(8'h55, 8'hAA, "sel_low reverse alternating");
        
        // Test with random values
        for (int i = 0; i < 10; i++) begin
            logic [SIZE-1:0] rand_a;
            logic [SIZE-1:0] rand_b;
            rand_a = $urandom;
            rand_b = $urandom;
            apply_and_check(rand_a, rand_b, $sformatf("sel_low random test %0d", i));
        end
        
        // Verify sel remains low throughout all tests
        if (sel !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_LOW] sel signal changed unexpectedly"); end
        end
        
        // All tests passed
        $display("PASS: [REQ_SEL_LOW]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Monitor for unexpected changes
    always @(dout) begin
        if (sel === 1'b0) begin
            if (dout !== in0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_LOW] Output changed unexpectedly: dout = %h, in0 = %h", dout, in0); end
            end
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
    
    // Testbench control
    int test_count = 0;
    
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
            test_count++;
            if (dout !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] %s: Expected dout=0x%0h, got 0x%0h", 
                       scenario, expected, dout); end
            end
        end
    endtask
    
    // Task to run a test scenario
    task automatic run_test(input [SIZE-1:0] data, input logic sel_val, input string scenario);
        begin
            in0 = data;
            in1 = data;
            sel = sel_val;
            #1; // Allow combinational logic to settle
            check_output(data, scenario);
        end
    endtask
    
    initial begin
        // Test 1: default_sel_equal_inputs - sel = 2'b10 (undefined for 1-bit)
        // Using 2-bit value to create undefined state for 1-bit sel
        in0 = 8'hA5;
        in1 = 8'hA5;
        sel = 1'bx; // X state
        #1;
        check_output(8'hA5, "default_sel_x_equal_inputs");
        
        // Test 2: default_sel_x_equal_inputs - explicit X
        run_test(8'h3C, 1'bx, "default_sel_x_equal_inputs");
        
        // Test 3: default_sel_z_equal_inputs - explicit Z
        run_test(8'hF0, 1'bz, "default_sel_z_equal_inputs");
        
        // Test 4: default_sel_equal_inputs - all zeros
        run_test(8'h00, 1'bx, "default_sel_equal_inputs");
        
        // Test 5: default_sel_equal_inputs - all ones
        run_test(8'hFF, 1'bz, "default_sel_equal_inputs");
        
        // Test 6: default_sel_equal_inputs - random pattern with X
        run_test(8'h55, 1'bx, "default_sel_equal_inputs");
        
        // Test 7: default_sel_equal_inputs - random pattern with Z
        run_test(8'hAA, 1'bz, "default_sel_equal_inputs");
        
        // Test 8: default_sel_equal_inputs - boundary values
        run_test(8'h01, 1'bx, "default_sel_equal_inputs");
        run_test(8'h80, 1'bz, "default_sel_equal_inputs");
        
        // Test 9: default_sel_equal_inputs - multiple patterns
        for (int i = 0; i < 10; i++) begin
            logic [SIZE-1:0] test_data;
            test_data = $urandom;
            run_test(test_data, 1'bx, "default_sel_equal_inputs");
            run_test(test_data, 1'bz, "default_sel_equal_inputs");
        end
        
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
    task check_output(input string scenario, input logic [SIZE-1:0] exp);
        begin
            #1; // Small delay for combinational logic to settle
            if (dout !== exp) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] %s: Expected %h, got %h", scenario, exp, dout); end
            end
        end
    endtask
    
    // Task to run a default sel test with unequal inputs
    task test_default_sel(input logic sel_value, input string scenario);
        begin
            // Set unequal inputs
            in0 = 8'hA5;
            in1 = 8'h5A;
            sel = sel_value;
            
            // Expected: all X's since inputs are unequal and sel is not 0 or 1
            expected_dout = {SIZE{1'bx}};
            
            check_output(scenario, expected_dout);
        end
    endtask
    
    initial begin
        // Test 1: default_sel_unequal_inputs - sel = 2'b10 (invalid for 1-bit)
        // Note: sel is 1-bit, so we can only test 0, 1, x, z
        // For 1-bit sel, the only undefined states are x and z
        // We'll test with x and z as specified in scenarios
        
        // Test 2: default_sel_x_unequal_inputs
        test_default_sel(1'bx, "default_sel_x_unequal_inputs");
        
        // Test 3: default_sel_z_unequal_inputs
        test_default_sel(1'bz, "default_sel_z_unequal_inputs");
        
        // Additional test: verify that normal operation still works
        // sel = 0 selects in0
        in0 = 8'hA5;
        in1 = 8'h5A;
        sel = 1'b0;
        expected_dout = in0;
        check_output("sel=0 selects in0", expected_dout);
        
        // sel = 1 selects in1
        sel = 1'b1;
        expected_dout = in1;
        check_output("sel=1 selects in1", expected_dout);
        
        // Test with different SIZE parameter to ensure parameterization works
        // This is done through the DUT instantiation with SIZE=8
        
        // Test with all possible input patterns for x and z sel
        // Test with in0 > in1
        in0 = 8'hFF;
        in1 = 8'h00;
        sel = 1'bx;
        expected_dout = {SIZE{1'bx}};
        check_output("default_sel_x_unequal_inputs_max_min", expected_dout);
        
        // Test with in0 < in1
        in0 = 8'h00;
        in1 = 8'hFF;
        sel = 1'bz;
        expected_dout = {SIZE{1'bx}};
        check_output("default_sel_z_unequal_inputs_min_max", expected_dout);
        
        // Test with random unequal values
        in0 = 8'h12;
        in1 = 8'h34;
        sel = 1'bx;
        expected_dout = {SIZE{1'bx}};
        check_output("default_sel_x_unequal_inputs_random", expected_dout);
        
        in0 = 8'h56;
        in1 = 8'h78;
        sel = 1'bz;
        expected_dout = {SIZE{1'bx}};
        check_output("default_sel_z_unequal_inputs_random2", expected_dout);
        
        // Verify that when inputs are equal, output is the input value even with x sel
        in0 = 8'hAA;
        in1 = 8'hAA;
        sel = 1'bx;
        expected_dout = in0; // When inputs equal, output is that value
        check_output("default_sel_x_equal_inputs", expected_dout);
        
        // Verify that when inputs are equal, output is the input value even with z sel
        sel = 1'bz;
        expected_dout = in0;
        check_output("default_sel_z_equal_inputs", expected_dout);
        
        // All tests passed
        $display("PASS: [REQ_DEFAULT_UNEQUAL_INPUTS]");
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
