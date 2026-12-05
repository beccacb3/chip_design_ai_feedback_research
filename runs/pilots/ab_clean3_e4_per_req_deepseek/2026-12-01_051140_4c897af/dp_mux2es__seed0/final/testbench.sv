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
    task automatic check_output(input string scenario);
        begin
            test_count++;
            if (dout !== expected_dout) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_HIGH] %s: Expected dout = %0h, got %0h (sel=%b, in0=%0h, in1=%0h)", 
                       scenario, expected_dout, dout, sel, in0, in1); end
            end
        end
    endtask
    
    // Task to apply stimulus and check
    task automatic apply_and_check(input logic [SIZE-1:0] a, 
                                   input logic [SIZE-1:0] b,
                                   input logic            s,
                                   input string           scenario);
        begin
            in0 = a;
            in1 = b;
            sel = s;
            #1; // Allow combinational logic to settle
            
            // Set expected value based on sel
            if (s === 1'b1) begin
                expected_dout = b;
            end
            else if (s === 1'b0) begin
                expected_dout = a;
            end
            else begin
                // For X/Z sel, check default behavior
                if (a === b) begin
                    expected_dout = a;
                end
                else begin
                    expected_dout = {SIZE{1'bx}};
                end
            end
            
            check_output(scenario);
        end
    endtask
    
    // Initial block for test sequence
    initial begin
        // Initialize inputs
        in0 = '0;
        in1 = '0;
        sel = 1'b0;
        #1;
        
        // Test 1: sel_high - Basic selection with sel=1
        $display("Test 1: sel_high - Basic selection");
        apply_and_check(8'h00, 8'hFF, 1'b1, "sel_high basic");
        
        // Test 2: sel_high - Different data values
        $display("Test 2: sel_high_distinct_data - Different data values");
        apply_and_check(8'hAA, 8'h55, 1'b1, "sel_high distinct data");
        apply_and_check(8'hFF, 8'h00, 1'b1, "sel_high distinct data 2");
        apply_and_check(8'h12, 8'h34, 1'b1, "sel_high distinct data 3");
        
        // Test 3: sel_high_same_data - Same data on both inputs
        $display("Test 3: sel_high_same_data - Same data on both inputs");
        apply_and_check(8'hAB, 8'hAB, 1'b1, "sel_high same data");
        apply_and_check(8'h00, 8'h00, 1'b1, "sel_high same data zero");
        apply_and_check(8'hFF, 8'hFF, 1'b1, "sel_high same data max");
        
        // Test 4: Boundary values
        $display("Test 4: Boundary values with sel=1");
        apply_and_check(8'h00, 8'h00, 1'b1, "sel_high boundary zero");
        apply_and_check(8'hFF, 8'hFF, 1'b1, "sel_high boundary max");
        apply_and_check(8'h00, 8'hFF, 1'b1, "sel_high boundary min/max");
        apply_and_check(8'hFF, 8'h00, 1'b1, "sel_high boundary max/min");
        
        // Test 5: Random values
        $display("Test 5: Random values with sel=1");
        for (int i = 0; i < 10; i++) begin
            logic [SIZE-1:0] rand_a, rand_b;
            rand_a = $urandom;
            rand_b = $urandom;
            apply_and_check(rand_a, rand_b, 1'b1, "sel_high random");
        end
        
        // Test 6: Verify sel=0 still works (sanity check)
        $display("Test 6: Sanity check sel=0");
        apply_and_check(8'h11, 8'h22, 1'b0, "sel_low sanity");
        
        // Test 7: Verify X/Z handling in default case
        $display("Test 7: X/Z handling");
        // When sel is X and inputs differ, output should be X
        in0 = 8'h00;
        in1 = 8'hFF;
        sel = 1'bx;
        #1;
        if (dout !== {SIZE{1'bx}}) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_HIGH] X sel with different inputs: Expected X, got %0h", dout); end
        end
        test_count++;
        
        // When sel is X and inputs are same, output should be that value
        in0 = 8'h55;
        in1 = 8'h55;
        sel = 1'bx;
        #1;
        if (dout !== 8'h55) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_HIGH] X sel with same inputs: Expected 0x55, got %0h", dout); end
        end
        test_count++;
        
        // When sel is Z and inputs differ, output should be X
        in0 = 8'h00;
        in1 = 8'hFF;
        sel = 1'bz;
        #1;
        if (dout !== {SIZE{1'bx}}) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_HIGH] Z sel with different inputs: Expected X, got %0h", dout); end
        end
        test_count++;
        
        // When sel is Z and inputs are same, output should be that value
        in0 = 8'hAA;
        in1 = 8'hAA;
        sel = 1'bz;
        #1;
        if (dout !== 8'hAA) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_HIGH] Z sel with same inputs: Expected 0xAA, got %0h", dout); end
        end
        test_count++;
        
        // Test 8: Verify all bits of output for sel=1
        $display("Test 8: All bits verification with sel=1");
        for (int i = 0; i < SIZE; i++) begin
            logic [SIZE-1:0] test_val;
            test_val = (1 << i);
            apply_and_check(8'h00, test_val, 1'b1, "sel_high single bit");
        end
        
        // Test 9: Alternating patterns
        $display("Test 9: Alternating patterns with sel=1");
        apply_and_check(8'hAA, 8'h55, 1'b1, "sel_high alternating");
        apply_and_check(8'h55, 8'hAA, 1'b1, "sel_high alternating reverse");
        apply_and_check(8'hF0, 8'h0F, 1'b1, "sel_high nibble swap");
        
        // Test 10: Verify output stability with multiple changes
        $display("Test 10: Output stability with sel=1");
        in0 = 8'h00;
        in1 = 8'hFF;
        sel = 1'b1;
        #1;
        expected_dout = 8'hFF;
        check_output("sel_high stability");
        
        // Change in0, output should remain in1
        in0 = 8'h11;
        #1;
        check_output("sel_high in0 change");
        
        // Change in1, output should follow
        in1 = 8'h22;
        #1;
        expected_dout = 8'h22;
        check_output("sel_high in1 change");
        
        // Change both, output should follow in1
        in0 = 8'h33;
        in1 = 8'h44;
        #1;
        expected_dout = 8'h44;
        check_output("sel_high both change");
        
        // Test 11: Verify with different SIZE parameter
        $display("Test 11: Different SIZE parameter check");
        // This test uses the default SIZE=1 instance implicitly
        // We'll test with the current SIZE=8 instance
        apply_and_check(8'h01, 8'h80, 1'b1, "sel_high MSB test");
        
        // Summary
        $display("Total checks performed: %0d", test_count);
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
    task check_output(input [SIZE-1:0] expected, input string scenario);
        begin
            #1; // Small delay for combinational logic to settle
            if (dout !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_LOW] %s: Expected dout=0x%0h, got 0x%0h (in0=0x%0h, in1=0x%0h, sel=%b)", 
                       scenario, expected, dout, in0, in1, sel); end
            end
        end
    endtask
    
    // Test procedure
    initial begin
        // Initialize inputs
        in0 = '0;
        in1 = '0;
        sel = 1'b0;
        
        // Test 1: sel_low - basic selection with sel=0
        // Both inputs same value
        in0 = 8'hA5;
        in1 = 8'hA5;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_same_data");
        
        // Test 2: sel_low_distinct_data - different input values
        in0 = 8'h3C;
        in1 = 8'hC3;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_distinct_data");
        
        // Test 3: sel_low - another distinct data pattern
        in0 = 8'hFF;
        in1 = 8'h00;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_distinct_data_2");
        
        // Test 4: sel_low - boundary values
        in0 = 8'h00;
        in1 = 8'hFF;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_boundary");
        
        // Test 5: sel_low - random pattern
        in0 = 8'h5A;
        in1 = 8'hA5;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_random");
        
        // Test 6: sel_low - verify sel=0 always selects in0 regardless of in1
        // Test with multiple different in1 values while sel=0
        in0 = 8'h12;
        in1 = 8'h34;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_verify_in0");
        
        in1 = 8'h56;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_verify_in0_2");
        
        in1 = 8'h78;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_verify_in0_3");
        
        // Test 7: sel_low - all zeros
        in0 = 8'h00;
        in1 = 8'h00;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_all_zeros");
        
        // Test 8: sel_low - all ones
        in0 = 8'hFF;
        in1 = 8'hFF;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_all_ones");
        
        // Test 9: sel_low - alternating pattern
        in0 = 8'hAA;
        in1 = 8'h55;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_alternating");
        
        // Test 10: sel_low - verify output changes with in0 changes
        in0 = 8'h01;
        in1 = 8'h80;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_in0_change_1");
        
        in0 = 8'h02;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_in0_change_2");
        
        in0 = 8'h04;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_in0_change_3");
        
        // Test 11: sel_low - verify output is stable when inputs change
        // while sel remains 0
        in0 = 8'h10;
        in1 = 8'h20;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_stable_1");
        
        in1 = 8'h30; // Change in1, should not affect output
        expected_dout = in0;
        check_output(expected_dout, "sel_low_stable_2");
        
        in1 = 8'h40; // Change in1 again
        expected_dout = in0;
        check_output(expected_dout, "sel_low_stable_3");
        
        // Test 12: sel_low - verify with different SIZE parameter
        // This test uses the default SIZE=8, but we can also test with
        // a smaller size if needed. For now, we've covered the main cases.
        
        // All tests passed
        $display("PASS: [REQ_SEL_LOW]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Monitor for debugging (optional)
    // initial begin
    //     $monitor("Time=%0t sel=%b in0=0x%0h in1=0x%0h dout=0x%0h", 
    //              $time, sel, in0, in1, dout);
    // end

endmodule

// ===== Requirement Group: REQ_DEFAULT_EQUAL_INPUTS =====
module tb_REQ_DEFAULT_EQUAL_INPUTS;
    reg __req_done = 1'b0;
    parameter SIZE = 8;
    
    // DUT signals
    logic [SIZE-1:0] in0, in1;
    logic sel;
    logic [SIZE-1:0] dout;
    
    // Testbench control
    int error_count = 0;
    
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
            #1; // Small delay for combinational logic to settle
            if (dout !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] %s: Expected %h, got %h", scenario, expected, dout); end
            end
        end
    endtask
    
    // Task to run a test scenario
    task automatic run_test(input [SIZE-1:0] test_in0, input [SIZE-1:0] test_in1, input test_sel, input string scenario);
        begin
            in0 = test_in0;
            in1 = test_in1;
            sel = test_sel;
            check_output(test_in0, scenario); // Since inputs are equal, expected is in0
        end
    endtask
    
    initial begin
        $display("Starting REQ_DEFAULT_EQUAL_INPUTS tests");
        
        // Test 1: default_sel_equal_inputs - sel = 2'b10 (undefined state)
        run_test(8'hA5, 8'hA5, 1'b1, "default_sel_equal_inputs_1");
        run_test(8'h00, 8'h00, 1'b1, "default_sel_equal_inputs_2");
        run_test(8'hFF, 8'hFF, 1'b1, "default_sel_equal_inputs_3");
        
        // Test 2: default_sel_x_equal_inputs - sel = 1'bx
        run_test(8'hA5, 8'hA5, 1'bx, "default_sel_x_equal_inputs_1");
        run_test(8'h00, 8'h00, 1'bx, "default_sel_x_equal_inputs_2");
        run_test(8'hFF, 8'hFF, 1'bx, "default_sel_x_equal_inputs_3");
        
        // Test 3: default_sel_z_equal_inputs - sel = 1'bz
        run_test(8'hA5, 8'hA5, 1'bz, "default_sel_z_equal_inputs_1");
        run_test(8'h00, 8'h00, 1'bz, "default_sel_z_equal_inputs_2");
        run_test(8'hFF, 8'hFF, 1'bz, "default_sel_z_equal_inputs_3");
        
        // Additional edge cases with different equal values
        run_test(8'h01, 8'h01, 1'bx, "default_sel_x_equal_inputs_edge_1");
        run_test(8'h80, 8'h80, 1'bz, "default_sel_z_equal_inputs_edge_1");
        run_test(8'h7F, 8'h7F, 1'b1, "default_sel_equal_inputs_edge_1");
        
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
    task check_output(input string scenario);
        if (dout !== expected_dout) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] %s: dout = %h, expected = %h", 
                   scenario, dout, expected_dout); end
        end
    endtask
    
    // Task to run a test scenario
    task run_scenario(input string scenario, input logic sel_value);
        // Set unequal inputs
        in0 = 8'hA5;
        in1 = 8'h5A;
        sel = sel_value;
        
        // Expected output for undefined sel with unequal inputs is all X's
        expected_dout = {SIZE{1'bx}};
        
        // Wait for combinational logic to settle
        #1;
        
        // Check output
        check_output(scenario);
    endtask
    
    initial begin
        // Test 1: default_sel_unequal_inputs - sel = 2'b10 (undefined for 1-bit)
        // Since sel is 1-bit, we can only test 1'b0, 1'b1, 1'bx, 1'bz
        // For 1-bit sel, undefined states are x and z
        
        // Test 2: default_sel_x_unequal_inputs - sel = 1'bx
        run_scenario("default_sel_x_unequal_inputs", 1'bx);
        
        // Test 3: default_sel_z_unequal_inputs - sel = 1'bz
        run_scenario("default_sel_z_unequal_inputs", 1'bz);
        
        // Additional test: verify normal operation still works
        // sel = 0 selects in0
        in0 = 8'hA5;
        in1 = 8'h5A;
        sel = 1'b0;
        expected_dout = in0;
        #1;
        check_output("sel=0 normal operation");
        
        // sel = 1 selects in1
        sel = 1'b1;
        expected_dout = in1;
        #1;
        check_output("sel=1 normal operation");
        
        // Test with different unequal values
        in0 = 8'hFF;
        in1 = 8'h00;
        sel = 1'bx;
        expected_dout = {SIZE{1'bx}};
        #1;
        check_output("default_sel_x_unequal_inputs_FF_00");
        
        sel = 1'bz;
        #1;
        check_output("default_sel_z_unequal_inputs_FF_00");
        
        // Test with all bits different
        in0 = 8'hAA;
        in1 = 8'h55;
        sel = 1'bx;
        expected_dout = {SIZE{1'bx}};
        #1;
        check_output("default_sel_x_unequal_inputs_AA_55");
        
        sel = 1'bz;
        #1;
        check_output("default_sel_z_unequal_inputs_AA_55");
        
        // Test with SIZE=1 to verify parameterization
        // Note: We're using SIZE=8 for this testbench, but the DUT parameter is tested
        // through the instantiation. The behavior should be consistent.
        
        $display("PASS: [REQ_DEFAULT_UNEQUAL_INPUTS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Monitor for debugging (optional)
    initial begin
        $monitor("Time=%0t sel=%b in0=%h in1=%h dout=%h", 
                 $time, sel, in0, in1, dout);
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
