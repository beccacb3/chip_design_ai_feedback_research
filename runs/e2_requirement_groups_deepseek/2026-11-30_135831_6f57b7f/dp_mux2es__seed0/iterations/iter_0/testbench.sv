`timescale 1ns/1ps

module tb_dp_mux2es;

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
    task automatic check_output(input string test_name, input [SIZE-1:0] expected);
        begin
            #1; // Small delay for combinational logic to settle
            if (dout !== expected) begin
                $fatal(1, "FAIL [%s]: Expected %h, got %h (in0=%h, in1=%h, sel=%b)", 
                       test_name, expected, dout, in0, in1, sel);
            end
            test_count++;
        end
    endtask
    
    // Task to run a test case
    task automatic run_test(input string test_name, 
                           input [SIZE-1:0] a, 
                           input [SIZE-1:0] b, 
                           input logic s,
                           input [SIZE-1:0] expected);
        begin
            in0 = a;
            in1 = b;
            sel = s;
            check_output(test_name, expected);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        in0 = '0;
        in1 = '0;
        sel = 0;
        #10;
        
        // [REQ_SEL_HIGH] Test sel=1 with distinct data
        run_test("REQ_SEL_HIGH sel_high_distinct_data", 8'hAA, 8'h55, 1'b1, 8'h55);
        
        // [REQ_SEL_HIGH] Test sel=1 with same data
        run_test("REQ_SEL_HIGH sel_high_same_data", 8'h3C, 8'h3C, 1'b1, 8'h3C);
        
        // [REQ_SEL_HIGH] Test sel=1 with all ones
        run_test("REQ_SEL_HIGH sel_high_all_ones", 8'h00, 8'hFF, 1'b1, 8'hFF);
        
        // [REQ_SEL_LOW] Test sel=0 with distinct data
        run_test("REQ_SEL_LOW sel_low_distinct_data", 8'hAA, 8'h55, 1'b0, 8'hAA);
        
        // [REQ_SEL_LOW] Test sel=0 with same data
        run_test("REQ_SEL_LOW sel_low_same_data", 8'h3C, 8'h3C, 1'b0, 8'h3C);
        
        // [REQ_SEL_LOW] Test sel=0 with all zeros
        run_test("REQ_SEL_LOW sel_low_all_zeros", 8'h00, 8'hFF, 1'b0, 8'h00);
        
        // [REQ_DEFAULT_EQUAL_INPUTS] Test sel=x with equal inputs
        run_test("REQ_DEFAULT_EQUAL_INPUTS default_sel_x_equal_inputs", 8'hA5, 8'hA5, 1'bx, 8'hA5);
        
        // [REQ_DEFAULT_EQUAL_INPUTS] Test sel=z with equal inputs
        run_test("REQ_DEFAULT_EQUAL_INPUTS default_sel_z_equal_inputs", 8'h5A, 8'h5A, 1'bz, 8'h5A);
        
        // [REQ_DEFAULT_EQUAL_INPUTS] Test sel=x with equal zero inputs
        run_test("REQ_DEFAULT_EQUAL_INPUTS default_sel_x_equal_zero", 8'h00, 8'h00, 1'bx, 8'h00);
        
        // [REQ_DEFAULT_UNEQUAL_INPUTS] Test sel=x with unequal inputs
        run_test("REQ_DEFAULT_UNEQUAL_INPUTS default_sel_x_unequal_inputs", 8'hAA, 8'h55, 1'bx, {SIZE{1'bx}});
        
        // [REQ_DEFAULT_UNEQUAL_INPUTS] Test sel=z with unequal inputs
        run_test("REQ_DEFAULT_UNEQUAL_INPUTS default_sel_z_unequal_inputs", 8'hF0, 8'h0F, 1'bz, {SIZE{1'bx}});
        
        // [REQ_DEFAULT_UNEQUAL_INPUTS] Test sel=x with one input zero
        run_test("REQ_DEFAULT_UNEQUAL_INPUTS default_sel_x_one_zero", 8'h00, 8'hFF, 1'bx, {SIZE{1'bx}});
        
        // Additional edge cases
        // Test with maximum width values
        run_test("REQ_SEL_HIGH max_width_values", {SIZE{1'b1}}, {SIZE{1'b0}}, 1'b1, {SIZE{1'b0}});
        run_test("REQ_SEL_LOW max_width_values", {SIZE{1'b1}}, {SIZE{1'b0}}, 1'b0, {SIZE{1'b1}});
        
        // Test with alternating patterns
        logic [SIZE-1:0] pattern_a, pattern_b;
        pattern_a = '0;
        pattern_b = '0;
        for (int i = 0; i < SIZE; i++) begin
            if (i % 2 == 0) begin
                pattern_a[i] = 1'b1;
                pattern_b[i] = 1'b0;
            end else begin
                pattern_a[i] = 1'b0;
                pattern_b[i] = 1'b1;
            end
        end
        
        run_test("REQ_SEL_HIGH alternating_pattern", pattern_a, pattern_b, 1'b1, pattern_b);
        run_test("REQ_SEL_LOW alternating_pattern", pattern_a, pattern_b, 1'b0, pattern_a);
        
        // Test with random values
        for (int i = 0; i < 10; i++) begin
            logic [SIZE-1:0] rand_a, rand_b;
            rand_a = $random;
            rand_b = $random;
            run_test($sformatf("REQ_SEL_HIGH random_test_%0d", i), rand_a, rand_b, 1'b1, rand_b);
            run_test($sformatf("REQ_SEL_LOW random_test_%0d", i), rand_a, rand_b, 1'b0, rand_a);
        end
        
        // Test default case with equal random values
        for (int i = 0; i < 5; i++) begin
            logic [SIZE-1:0] rand_val;
            rand_val = $random;
            run_test($sformatf("REQ_DEFAULT_EQUAL_INPUTS random_equal_%0d", i), 
                    rand_val, rand_val, 1'bx, rand_val);
        end
        
        // Test default case with unequal random values
        for (int i = 0; i < 5; i++) begin
            logic [SIZE-1:0] rand_a, rand_b;
            rand_a = $random;
            rand_b = $random;
            if (rand_a != rand_b) begin
                run_test($sformatf("REQ_DEFAULT_UNEQUAL_INPUTS random_unequal_%0d", i), 
                        rand_a, rand_b, 1'bz, {SIZE{1'bx}});
            end
        end
        
        // Test with SIZE=1 edge case (separate instance)
        // Note: We can't easily test different SIZE with same instance, 
        // but we can verify the parameterized behavior works correctly
        
        $display("ALL TESTS PASSED");
        $display("Total tests executed: %0d", test_count);
        $finish;
    end

endmodule
