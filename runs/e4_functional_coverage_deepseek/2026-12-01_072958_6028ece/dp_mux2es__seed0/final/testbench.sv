`timescale 1ns/1ps

module tb_dp_mux2es;

    // Parameters
    parameter SIZE = 8;
    
    // DUT signals
    logic [SIZE-1:0] in0;
    logic [SIZE-1:0] in1;
    logic sel;
    logic [SIZE-1:0] dout;
    
    // Expected output
    logic [SIZE-1:0] expected_dout;
    
    // Test control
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
                           input s,
                           input [SIZE-1:0] expected);
        begin
            in0 = a;
            in1 = b;
            sel = s;
            check_output(test_name, expected);
        end
    endtask
    
    // Initial block for test sequence
    initial begin
        $display("Starting dp_mux2es testbench with SIZE=%0d", SIZE);
        
        // ============================================================
        // [REQ_SEL_HIGH] Tests
        // ============================================================
        
        // sel_high: Basic high selection
        run_test("REQ_SEL_HIGH sel_high", 8'h00, 8'hFF, 1'b1, 8'hFF);
        
        // sel_high_distinct_data: High selection with distinct data
        run_test("REQ_SEL_HIGH sel_high_distinct_data", 8'hAA, 8'h55, 1'b1, 8'h55);
        
        // sel_high_same_data: High selection with same data
        run_test("REQ_SEL_HIGH sel_high_same_data", 8'h3C, 8'h3C, 1'b1, 8'h3C);
        
        // ============================================================
        // [REQ_SEL_LOW] Tests
        // ============================================================
        
        // sel_low: Basic low selection
        run_test("REQ_SEL_LOW sel_low", 8'hFF, 8'h00, 1'b0, 8'hFF);
        
        // sel_low_distinct_data: Low selection with distinct data
        run_test("REQ_SEL_LOW sel_low_distinct_data", 8'h55, 8'hAA, 1'b0, 8'h55);
        
        // sel_low_same_data: Low selection with same data
        run_test("REQ_SEL_LOW sel_low_same_data", 8'hC3, 8'hC3, 1'b0, 8'hC3);
        
        // ============================================================
        // [REQ_DEFAULT_EQUAL_INPUTS] Tests
        // ============================================================
        
        // default_sel_equal_inputs: Default case with equal inputs (sel=2'b10)
        run_test("REQ_DEFAULT_EQUAL_INPUTS default_sel_equal_inputs", 
                 8'h5A, 8'h5A, 1'bx, 8'h5A);
        
        // default_sel_x_equal_inputs: Default case with X and equal inputs
        run_test("REQ_DEFAULT_EQUAL_INPUTS default_sel_x_equal_inputs", 
                 8'hA5, 8'hA5, 1'bx, 8'hA5);
        
        // default_sel_z_equal_inputs: Default case with Z and equal inputs
        run_test("REQ_DEFAULT_EQUAL_INPUTS default_sel_z_equal_inputs", 
                 8'h0F, 8'h0F, 1'bz, 8'h0F);
        
        // ============================================================
        // [REQ_DEFAULT_UNEQUAL_INPUTS] Tests
        // ============================================================
        
        // default_sel_unequal_inputs: Default case with unequal inputs
        run_test("REQ_DEFAULT_UNEQUAL_INPUTS default_sel_unequal_inputs", 
                 8'h12, 8'h34, 1'bx, {SIZE{1'bx}});
        
        // default_sel_x_unequal_inputs: Default case with X and unequal inputs
        run_test("REQ_DEFAULT_UNEQUAL_INPUTS default_sel_x_unequal_inputs", 
                 8'hAB, 8'hCD, 1'bx, {SIZE{1'bx}});
        
        // default_sel_z_unequal_inputs: Default case with Z and unequal inputs
        run_test("REQ_DEFAULT_UNEQUAL_INPUTS default_sel_z_unequal_inputs", 
                 8'h01, 8'h10, 1'bz, {SIZE{1'bx}});
        
        // ============================================================
        // Additional edge cases
        // ============================================================
        
        // Test with all zeros
        run_test("REQ_SEL_LOW all_zeros", 8'h00, 8'h00, 1'b0, 8'h00);
        run_test("REQ_SEL_HIGH all_zeros", 8'h00, 8'h00, 1'b1, 8'h00);
        
        // Test with all ones
        run_test("REQ_SEL_LOW all_ones", 8'hFF, 8'hFF, 1'b0, 8'hFF);
        run_test("REQ_SEL_HIGH all_ones", 8'hFF, 8'hFF, 1'b1, 8'hFF);
        
        // Test with alternating patterns
        run_test("REQ_SEL_LOW alternating", 8'hAA, 8'h55, 1'b0, 8'hAA);
        run_test("REQ_SEL_HIGH alternating", 8'hAA, 8'h55, 1'b1, 8'h55);
        
        // Test with random-looking values
        run_test("REQ_SEL_LOW random1", 8'h3C, 8'hC3, 1'b0, 8'h3C);
        run_test("REQ_SEL_HIGH random1", 8'h3C, 8'hC3, 1'b1, 8'hC3);
        
        // Test default with equal inputs and different values
        run_test("REQ_DEFAULT_EQUAL_INPUTS equal_zeros", 8'h00, 8'h00, 1'bx, 8'h00);
        run_test("REQ_DEFAULT_EQUAL_INPUTS equal_ones", 8'hFF, 8'hFF, 1'bz, 8'hFF);
        
        // Test default with unequal inputs and different values
        run_test("REQ_DEFAULT_UNEQUAL_INPUTS unequal_zeros_ones", 
                 8'h00, 8'hFF, 1'bx, {SIZE{1'bx}});
        run_test("REQ_DEFAULT_UNEQUAL_INPUTS unequal_ones_zeros", 
                 8'hFF, 8'h00, 1'bz, {SIZE{1'bx}});
        
        // ============================================================
        // Test with different SIZE parameter (smaller)
        // ============================================================
        // Note: We can't easily change SIZE after instantiation, 
        // but we can test with the current SIZE
        
        // Test with boundary values
        run_test("REQ_SEL_LOW boundary", 8'h80, 8'h7F, 1'b0, 8'h80);
        run_test("REQ_SEL_HIGH boundary", 8'h80, 8'h7F, 1'b1, 8'h7F);
        
        // Test with single bit difference
        run_test("REQ_SEL_LOW single_bit_diff", 8'h01, 8'h00, 1'b0, 8'h01);
        run_test("REQ_SEL_HIGH single_bit_diff", 8'h01, 8'h00, 1'b1, 8'h00);
        
        // Test default with single bit difference
        run_test("REQ_DEFAULT_UNEQUAL_INPUTS single_bit_diff", 
                 8'h01, 8'h00, 1'bx, {SIZE{1'bx}});
        
        // ============================================================
        // Test with X and Z values in data inputs
        // ============================================================
        
        // X in data inputs with sel=0
        in0 = {SIZE{1'bx}};
        in1 = 8'hFF;
        sel = 1'b0;
        check_output("REQ_SEL_LOW x_in_data", {SIZE{1'bx}});
        
        // X in data inputs with sel=1
        in0 = 8'hFF;
        in1 = {SIZE{1'bx}};
        sel = 1'b1;
        check_output("REQ_SEL_HIGH x_in_data", {SIZE{1'bx}});
        
        // Z in data inputs with sel=0
        in0 = {SIZE{1'bz}};
        in1 = 8'h00;
        sel = 1'b0;
        check_output("REQ_SEL_LOW z_in_data", {SIZE{1'bz}});
        
        // Z in data inputs with sel=1
        in0 = 8'h00;
        in1 = {SIZE{1'bz}};
        sel = 1'b1;
        check_output("REQ_SEL_HIGH z_in_data", {SIZE{1'bz}});
        
        // ============================================================
        // Test with X and Z in sel with equal data
        // ============================================================
        
        // X in sel with equal data
        in0 = 8'h55;
        in1 = 8'h55;
        sel = 1'bx;
        check_output("REQ_DEFAULT_EQUAL_INPUTS x_sel_equal", 8'h55);
        
        // Z in sel with equal data
        in0 = 8'hAA;
        in1 = 8'hAA;
        sel = 1'bz;
        check_output("REQ_DEFAULT_EQUAL_INPUTS z_sel_equal", 8'hAA);
        
        // ============================================================
        // Test with X and Z in sel with unequal data
        // ============================================================
        
        // X in sel with unequal data
        in0 = 8'h55;
        in1 = 8'hAA;
        sel = 1'bx;
        check_output("REQ_DEFAULT_UNEQUAL_INPUTS x_sel_unequal", {SIZE{1'bx}});
        
        // Z in sel with unequal data
        in0 = 8'hAA;
        in1 = 8'h55;
        sel = 1'bz;
        check_output("REQ_DEFAULT_UNEQUAL_INPUTS z_sel_unequal", {SIZE{1'bx}});
        
        // ============================================================
        // Test with 2-bit sel (should be treated as default)
        // ============================================================
        
        // Note: sel is 1-bit, so we can't test 2-bit values directly
        // But we can test with 1'bx and 1'bz which are the undefined states
        
        // ============================================================
        // Final summary
        // ============================================================
        
        $display("ALL TESTS PASSED");
        $display("Total test cases executed: %0d", test_count);
        $finish;
    end

endmodule
