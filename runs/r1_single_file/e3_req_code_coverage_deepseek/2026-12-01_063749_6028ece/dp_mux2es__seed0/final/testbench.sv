`timescale 1ns/1ps

module tb_dp_mux2es;
    parameter SIZE = 8;
    
    // DUT signals
    logic [SIZE-1:0] in0, in1, dout;
    logic sel;
    
    // Testbench local variables
    logic [SIZE-1:0] expected;
    int test_count = 0;
    
    // DUT instantiation
    dp_mux2es #(.SIZE(SIZE)) dut (
        .dout(dout),
        .in0(in0),
        .in1(in1),
        .sel(sel)
    );
    
    // Task to check output
    task check_output(input [SIZE-1:0] exp, input string test_name, input string req_id);
        begin
            test_count++;
            #1; // Small delay for combinational logic to settle
            if (dout !== exp) begin
                $fatal(1, "[%s] FAIL: %s - Expected %h, got %h", req_id, test_name, exp, dout);
            end
        end
    endtask
    
    // Task to run a test case
    task run_test(input [SIZE-1:0] a, input [SIZE-1:0] b, input s, input [SIZE-1:0] exp, 
                  input string test_name, input string req_id);
        begin
            in0 = a;
            in1 = b;
            sel = s;
            #1; // Apply stimulus
            check_output(exp, test_name, req_id);
        end
    endtask
    
    // Test cases
    initial begin
        // Initialize signals
        in0 = '0;
        in1 = '0;
        sel = 0;
        #10;
        
        // [REQ_SEL_HIGH] Tests
        // sel_high: Basic high selection
        run_test(8'h00, 8'hFF, 1'b1, 8'hFF, "sel_high", "REQ_SEL_HIGH");
        
        // sel_high_distinct_data: High selection with distinct data
        run_test(8'hAA, 8'h55, 1'b1, 8'h55, "sel_high_distinct_data", "REQ_SEL_HIGH");
        
        // sel_high_same_data: High selection with same data
        run_test(8'h3C, 8'h3C, 1'b1, 8'h3C, "sel_high_same_data", "REQ_SEL_HIGH");
        
        // [REQ_SEL_LOW] Tests
        // sel_low: Basic low selection
        run_test(8'hFF, 8'h00, 1'b0, 8'hFF, "sel_low", "REQ_SEL_LOW");
        
        // sel_low_distinct_data: Low selection with distinct data
        run_test(8'h55, 8'hAA, 1'b0, 8'h55, "sel_low_distinct_data", "REQ_SEL_LOW");
        
        // sel_low_same_data: Low selection with same data
        run_test(8'h3C, 8'h3C, 1'b0, 8'h3C, "sel_low_same_data", "REQ_SEL_LOW");
        
        // [REQ_DEFAULT_EQUAL_INPUTS] Tests
        // default_sel_equal_inputs: Default case with equal inputs
        run_test(8'hA5, 8'hA5, 1'bx, 8'hA5, "default_sel_equal_inputs", "REQ_DEFAULT_EQUAL_INPUTS");
        
        // default_sel_x_equal_inputs: X selection with equal inputs
        run_test(8'h5A, 8'h5A, 1'bx, 8'h5A, "default_sel_x_equal_inputs", "REQ_DEFAULT_EQUAL_INPUTS");
        
        // default_sel_z_equal_inputs: Z selection with equal inputs
        run_test(8'hF0, 8'hF0, 1'bz, 8'hF0, "default_sel_z_equal_inputs", "REQ_DEFAULT_EQUAL_INPUTS");
        
        // [REQ_DEFAULT_UNEQUAL_INPUTS] Tests
        // default_sel_unequal_inputs: Default case with unequal inputs
        run_test(8'hAA, 8'h55, 1'bx, {SIZE{1'bx}}, "default_sel_unequal_inputs", "REQ_DEFAULT_UNEQUAL_INPUTS");
        
        // default_sel_x_unequal_inputs: X selection with unequal inputs
        run_test(8'h12, 8'h34, 1'bx, {SIZE{1'bx}}, "default_sel_x_unequal_inputs", "REQ_DEFAULT_UNEQUAL_INPUTS");
        
        // default_sel_z_unequal_inputs: Z selection with unequal inputs
        run_test(8'h56, 8'h78, 1'bz, {SIZE{1'bx}}, "default_sel_z_unequal_inputs", "REQ_DEFAULT_UNEQUAL_INPUTS");
        
        // Additional edge cases
        // Test with all zeros and all ones
        run_test(8'h00, 8'h00, 1'b1, 8'h00, "sel_high_all_zero", "REQ_SEL_HIGH");
        run_test(8'hFF, 8'hFF, 1'b0, 8'hFF, "sel_low_all_ones", "REQ_SEL_LOW");
        
        // Test with boundary values
        run_test(8'h01, 8'h80, 1'b1, 8'h80, "sel_high_boundary", "REQ_SEL_HIGH");
        run_test(8'h80, 8'h01, 1'b0, 8'h80, "sel_low_boundary", "REQ_SEL_LOW");
        
        // Test default with equal boundary values
        run_test(8'hFF, 8'hFF, 1'bx, 8'hFF, "default_equal_max", "REQ_DEFAULT_EQUAL_INPUTS");
        run_test(8'h00, 8'h00, 1'bz, 8'h00, "default_equal_min", "REQ_DEFAULT_EQUAL_INPUTS");
        
        // Test default with unequal boundary values
        run_test(8'h00, 8'hFF, 1'bx, {SIZE{1'bx}}, "default_unequal_min_max", "REQ_DEFAULT_UNEQUAL_INPUTS");
        run_test(8'hFF, 8'h00, 1'bz, {SIZE{1'bx}}, "default_unequal_max_min", "REQ_DEFAULT_UNEQUAL_INPUTS");
        
        // Test with random values
        run_test(8'h2D, 8'hE4, 1'b1, 8'hE4, "sel_high_random", "REQ_SEL_HIGH");
        run_test(8'h9B, 8'h37, 1'b0, 8'h9B, "sel_low_random", "REQ_SEL_LOW");
        run_test(8'hC1, 8'hC1, 1'bx, 8'hC1, "default_equal_random", "REQ_DEFAULT_EQUAL_INPUTS");
        run_test(8'h4E, 8'hB2, 1'bz, {SIZE{1'bx}}, "default_unequal_random", "REQ_DEFAULT_UNEQUAL_INPUTS");
        
        // Test all possible sel values with same inputs
        run_test(8'hA5, 8'hA5, 1'b0, 8'hA5, "sel_low_same", "REQ_SEL_LOW");
        run_test(8'hA5, 8'hA5, 1'b1, 8'hA5, "sel_high_same", "REQ_SEL_HIGH");
        run_test(8'hA5, 8'hA5, 1'bx, 8'hA5, "sel_x_same", "REQ_DEFAULT_EQUAL_INPUTS");
        run_test(8'hA5, 8'hA5, 1'bz, 8'hA5, "sel_z_same", "REQ_DEFAULT_EQUAL_INPUTS");
        
        // Test all possible sel values with different inputs
        run_test(8'hA5, 8'h5A, 1'b0, 8'hA5, "sel_low_diff", "REQ_SEL_LOW");
        run_test(8'hA5, 8'h5A, 1'b1, 8'h5A, "sel_high_diff", "REQ_SEL_HIGH");
        run_test(8'hA5, 8'h5A, 1'bx, {SIZE{1'bx}}, "sel_x_diff", "REQ_DEFAULT_UNEQUAL_INPUTS");
        run_test(8'hA5, 8'h5A, 1'bz, {SIZE{1'bx}}, "sel_z_diff", "REQ_DEFAULT_UNEQUAL_INPUTS");
        
        // Test with SIZE=1 edge case (using parameter override)
        // Note: We're using SIZE=8 for this testbench, but the logic is parameterizable
        
        $display("ALL TESTS PASSED");
        $display("Total tests executed: %0d", test_count);
        $finish;
    end

endmodule
