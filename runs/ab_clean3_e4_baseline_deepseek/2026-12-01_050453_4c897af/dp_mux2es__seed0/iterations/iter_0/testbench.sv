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
            test_count++;
            #1; // Small delay for combinational logic to settle
            if (dout !== expected) begin
                $fatal(1, "FAIL [%s]: Expected %h, got %h (in0=%h, in1=%h, sel=%b)", 
                       test_name, expected, dout, in0, in1, sel);
            end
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
        
        // ========== [REQ_SEL_HIGH] Tests ==========
        $display("Testing [REQ_SEL_HIGH]...");
        
        // sel_high: basic high selection
        run_test("sel_high [REQ_SEL_HIGH]", 8'h00, 8'hFF, 1'b1, 8'hFF);
        
        // sel_high_distinct_data: high selection with distinct data
        run_test("sel_high_distinct_data [REQ_SEL_HIGH]", 8'hAA, 8'h55, 1'b1, 8'h55);
        
        // sel_high_same_data: high selection with same data
        run_test("sel_high_same_data [REQ_SEL_HIGH]", 8'h3C, 8'h3C, 1'b1, 8'h3C);
        
        // ========== [REQ_SEL_LOW] Tests ==========
        $display("Testing [REQ_SEL_LOW]...");
        
        // sel_low: basic low selection
        run_test("sel_low [REQ_SEL_LOW]", 8'hFF, 8'h00, 1'b0, 8'hFF);
        
        // sel_low_distinct_data: low selection with distinct data
        run_test("sel_low_distinct_data [REQ_SEL_LOW]", 8'h55, 8'hAA, 1'b0, 8'h55);
        
        // sel_low_same_data: low selection with same data
        run_test("sel_low_same_data [REQ_SEL_LOW]", 8'h3C, 8'h3C, 1'b0, 8'h3C);
        
        // ========== [REQ_DEFAULT_EQUAL_INPUTS] Tests ==========
        $display("Testing [REQ_DEFAULT_EQUAL_INPUTS]...");
        
        // default_sel_equal_inputs: default case with equal inputs
        run_test("default_sel_equal_inputs [REQ_DEFAULT_EQUAL_INPUTS]", 8'hA5, 8'hA5, 1'bx, 8'hA5);
        
        // default_sel_x_equal_inputs: X selection with equal inputs
        run_test("default_sel_x_equal_inputs [REQ_DEFAULT_EQUAL_INPUTS]", 8'h5A, 8'h5A, 1'bx, 8'h5A);
        
        // default_sel_z_equal_inputs: Z selection with equal inputs
        run_test("default_sel_z_equal_inputs [REQ_DEFAULT_EQUAL_INPUTS]", 8'hF0, 8'hF0, 1'bz, 8'hF0);
        
        // ========== [REQ_DEFAULT_UNEQUAL_INPUTS] Tests ==========
        $display("Testing [REQ_DEFAULT_UNEQUAL_INPUTS]...");
        
        // default_sel_unequal_inputs: default case with unequal inputs
        run_test("default_sel_unequal_inputs [REQ_DEFAULT_UNEQUAL_INPUTS]", 8'hAA, 8'h55, 1'bx, {SIZE{1'bx}});
        
        // default_sel_x_unequal_inputs: X selection with unequal inputs
        run_test("default_sel_x_unequal_inputs [REQ_DEFAULT_UNEQUAL_INPUTS]", 8'h12, 8'h34, 1'bx, {SIZE{1'bx}});
        
        // default_sel_z_unequal_inputs: Z selection with unequal inputs
        run_test("default_sel_z_unequal_inputs [REQ_DEFAULT_UNEQUAL_INPUTS]", 8'hDE, 8'hAD, 1'bz, {SIZE{1'bx}});
        
        // ========== Additional edge cases ==========
        $display("Testing additional edge cases...");
        
        // Test with all zeros
        run_test("all_zeros_sel_high [REQ_SEL_HIGH]", 8'h00, 8'h00, 1'b1, 8'h00);
        run_test("all_zeros_sel_low [REQ_SEL_LOW]", 8'h00, 8'h00, 1'b0, 8'h00);
        
        // Test with all ones
        run_test("all_ones_sel_high [REQ_SEL_HIGH]", 8'hFF, 8'hFF, 1'b1, 8'hFF);
        run_test("all_ones_sel_low [REQ_SEL_LOW]", 8'hFF, 8'hFF, 1'b0, 8'hFF);
        
        // Test with alternating patterns
        run_test("alternating_sel_high [REQ_SEL_HIGH]", 8'hAA, 8'h55, 1'b1, 8'h55);
        run_test("alternating_sel_low [REQ_SEL_LOW]", 8'hAA, 8'h55, 1'b0, 8'hAA);
        
        // Test with random values
        run_test("random_sel_high [REQ_SEL_HIGH]", 8'h3C, 8'hC3, 1'b1, 8'hC3);
        run_test("random_sel_low [REQ_SEL_LOW]", 8'h3C, 8'hC3, 1'b0, 8'h3C);
        
        // Test default with equal inputs and different values
        run_test("default_equal_00 [REQ_DEFAULT_EQUAL_INPUTS]", 8'h00, 8'h00, 1'bx, 8'h00);
        run_test("default_equal_FF [REQ_DEFAULT_EQUAL_INPUTS]", 8'hFF, 8'hFF, 1'bx, 8'hFF);
        run_test("default_equal_AA [REQ_DEFAULT_EQUAL_INPUTS]", 8'hAA, 8'hAA, 1'bz, 8'hAA);
        
        // Test default with unequal inputs and different values
        run_test("default_unequal_00_FF [REQ_DEFAULT_UNEQUAL_INPUTS]", 8'h00, 8'hFF, 1'bx, {SIZE{1'bx}});
        run_test("default_unequal_FF_00 [REQ_DEFAULT_UNEQUAL_INPUTS]", 8'hFF, 8'h00, 1'bz, {SIZE{1'bx}});
        run_test("default_unequal_AA_55 [REQ_DEFAULT_UNEQUAL_INPUTS]", 8'hAA, 8'h55, 1'bx, {SIZE{1'bx}});
        
        // Test with X in data inputs (should still work for valid sel)
        run_test("x_data_sel_high [REQ_SEL_HIGH]", 8'hXX, 8'h55, 1'b1, 8'h55);
        run_test("x_data_sel_low [REQ_SEL_LOW]", 8'h55, 8'hXX, 1'b0, 8'h55);
        
        // Test with Z in data inputs (should still work for valid sel)
        run_test("z_data_sel_high [REQ_SEL_HIGH]", 8'hZZ, 8'h55, 1'b1, 8'h55);
        run_test("z_data_sel_low [REQ_SEL_LOW]", 8'h55, 8'hZZ, 1'b0, 8'h55);
        
        // Test with X in data inputs and default sel
        run_test("x_data_default_equal [REQ_DEFAULT_EQUAL_INPUTS]", 8'hXX, 8'hXX, 1'bx, 8'hXX);
        run_test("x_data_default_unequal [REQ_DEFAULT_UNEQUAL_INPUTS]", 8'hXX, 8'h55, 1'bx, {SIZE{1'bx}});
        
        // Test with Z in data inputs and default sel
        run_test("z_data_default_equal [REQ_DEFAULT_EQUAL_INPUTS]", 8'hZZ, 8'hZZ, 1'bz, 8'hZZ);
        run_test("z_data_default_unequal [REQ_DEFAULT_UNEQUAL_INPUTS]", 8'hZZ, 8'h55, 1'bz, {SIZE{1'bx}});
        
        // Test with mixed X/Z in data inputs
        run_test("mixed_xz_data_sel_high [REQ_SEL_HIGH]", 8'hXZ, 8'h55, 1'b1, 8'h55);
        run_test("mixed_xz_data_sel_low [REQ_SEL_LOW]", 8'h55, 8'hXZ, 1'b0, 8'h55);
        
        // Test with mixed X/Z in data inputs and default sel
        run_test("mixed_xz_data_default_equal [REQ_DEFAULT_EQUAL_INPUTS]", 8'hXZ, 8'hXZ, 1'bx, 8'hXZ);
        run_test("mixed_xz_data_default_unequal [REQ_DEFAULT_UNEQUAL_INPUTS]", 8'hXZ, 8'h55, 1'bx, {SIZE{1'bx}});
        
        // Test with all possible combinations of sel values
        run_test("sel_0_high_data [REQ_SEL_LOW]", 8'h00, 8'hFF, 1'b0, 8'h00);
        run_test("sel_1_high_data [REQ_SEL_HIGH]", 8'h00, 8'hFF, 1'b1, 8'hFF);
        run_test("sel_x_high_data [REQ_DEFAULT_UNEQUAL_INPUTS]", 8'h00, 8'hFF, 1'bx, {SIZE{1'bx}});
        run_test("sel_z_high_data [REQ_DEFAULT_UNEQUAL_INPUTS]", 8'h00, 8'hFF, 1'bz, {SIZE{1'bx}});
        
        // Test with same data and all sel values
        run_test("sel_0_same_data [REQ_SEL_LOW]", 8'h55, 8'h55, 1'b0, 8'h55);
        run_test("sel_1_same_data [REQ_SEL_HIGH]", 8'h55, 8'h55, 1'b1, 8'h55);
        run_test("sel_x_same_data [REQ_DEFAULT_EQUAL_INPUTS]", 8'h55, 8'h55, 1'bx, 8'h55);
        run_test("sel_z_same_data [REQ_DEFAULT_EQUAL_INPUTS]", 8'h55, 8'h55, 1'bz, 8'h55);
        
        // Test with boundary values
        run_test("boundary_sel_high [REQ_SEL_HIGH]", 8'h01, 8'h80, 1'b1, 8'h80);
        run_test("boundary_sel_low [REQ_SEL_LOW]", 8'h01, 8'h80, 1'b0, 8'h01);
        run_test("boundary_default_equal [REQ_DEFAULT_EQUAL_INPUTS]", 8'h80, 8'h80, 1'bx, 8'h80);
        run_test("boundary_default_unequal [REQ_DEFAULT_UNEQUAL_INPUTS]", 8'h01, 8'h80, 1'bx, {SIZE{1'bx}});
        
        // Test with MSB set
        run_test("msb_sel_high [REQ_SEL_HIGH]", 8'h80, 8'h7F, 1'b1, 8'h7F);
        run_test("msb_sel_low [REQ_SEL_LOW]", 8'h80, 8'h7F, 1'b0, 8'h80);
        run_test("msb_default_equal [REQ_DEFAULT_EQUAL_INPUTS]", 8'h80, 8'h80, 1'bz, 8'h80);
        run_test("msb_default_unequal [REQ_DEFAULT_UNEQUAL_INPUTS]", 8'h80, 8'h7F, 1'bx, {SIZE{1'bx}});
        
        // Test with LSB set
        run_test("lsb_sel_high [REQ_SEL_HIGH]", 8'h01, 8'hFE, 1'b1, 8'hFE);
        run_test("lsb_sel_low [REQ_SEL_LOW]", 8'h01, 8'hFE, 1'b0, 8'h01);
        run_test("lsb_default_equal [REQ_DEFAULT_EQUAL_INPUTS]", 8'h01, 8'h01, 1'bx, 8'h01);
        run_test("lsb_default_unequal [REQ_DEFAULT_UNEQUAL_INPUTS]", 8'h01, 8'hFE, 1'bx, {SIZE{1'bx}});
        
        // Test with random patterns
        run_test("random_pattern_1_sel_high [REQ_SEL_HIGH]", 8'hA5, 8'h5A, 1'b1, 8'h5A);
        run_test("random_pattern_1_sel_low [REQ_SEL_LOW]", 8'hA5, 8'h5A, 1'b0, 8'hA5);
        run_test("random_pattern_1_default_equal [REQ_DEFAULT_EQUAL_INPUTS]", 8'hA5, 8'hA5, 1'bz, 8'hA5);
        run_test("random_pattern_1_default_unequal [REQ_DEFAULT_UNEQUAL_INPUTS]", 8'hA5, 8'h5A, 1'bx, {SIZE{1'bx}});
        
        run_test("random_pattern_2_sel_high [REQ_SEL_HIGH]", 8'hC3, 8'h3C, 1'b1, 8'h3C);
        run_test("random_pattern_2_sel_low [REQ_SEL_LOW]", 8'hC3, 8'h3C, 1'b0, 8'hC3);
        run_test("random_pattern_2_default_equal [REQ_DEFAULT_EQUAL_INPUTS]", 8'hC3, 8'hC3, 1'bx, 8'hC3);
        run_test("random_pattern_2_default_unequal [REQ_DEFAULT_UNEQUAL_INPUTS]", 8'hC3, 8'h3C, 1'bz, {SIZE{1'bx}});
        
        run_test("random_pattern_3_sel_high [REQ_SEL_HIGH]", 8'h0F, 8'hF0, 1'b1, 8'hF0);
        run_test("random_pattern_3_sel_low [REQ_SEL_LOW]", 8'h0F, 8'hF0, 1'b0, 8'h0F);
        run_test("random_pattern_3_default_equal [REQ_DEFAULT_EQUAL_INPUTS]", 8'h0F, 8'h0F, 1'bz, 8'h0F);
        run_test("random_pattern_3_default_unequal [REQ_DEFAULT_UNEQUAL_INPUTS]", 8'h0F, 8'hF0, 1'bx, {SIZE{1'bx}});
        
        // Test with all possible 2-bit patterns (for smaller verification)
        // Using 8-bit values with only 2 bits set
        run_test("pattern_2bit_00_sel_high [REQ_SEL_HIGH]", 8'h00, 8'h03, 1'b1, 8'h03);
        run_test("pattern_2bit_00_sel_low [REQ_SEL_LOW]", 8'h00, 8'h03, 1'b0, 8'h00);
        run_test("pattern_2bit_00_default_equal [REQ_DEFAULT_EQUAL_INPUTS]", 8'h00, 8'h00, 1'bx, 8'h00);
        run_test("pattern_2bit_00_default_unequal [REQ_DEFAULT_UNEQUAL_INPUTS]", 8'h00, 8'h03, 1'bx, {SIZE{1'bx}});
        
        run_test("pattern_2bit_01_sel_high [REQ_SEL_HIGH]", 8'h01, 8'h02, 1'b1, 8'h02);
        run_test("pattern_2bit_01_sel_low [REQ_SEL_LOW]", 8'h01, 8'h02, 1'b0, 8'h01);
        run_test("pattern_2bit_01_default_equal [REQ_DEFAULT_EQUAL_INPUTS]", 8'h01, 8'h01, 1'bz, 8'h01);
        run_test("pattern_2bit_01_default_unequal [REQ_DEFAULT_UNEQUAL_INPUTS]", 8'h01, 8'h02, 1'bx, {SIZE{1'bx}});
        
        run_test("pattern_2bit_10_sel_high [REQ_SEL_HIGH]", 8'h02, 8'h01, 1'b1, 8'h01);
        run_test("pattern_2bit_10_sel_low [REQ_SEL_LOW]", 8'h02, 8'h01, 1'b0, 8'h02);
        run_test("pattern_2bit_10_default_equal [REQ_DEFAULT_EQUAL_INPUTS]", 8'h02, 8'h02, 1'bx, 8'h02);
        run_test("pattern_2bit_10_default_unequal [REQ_DEFAULT_UNEQUAL_INPUTS]", 8'h02, 8'h01, 1'bz, {SIZE{1'bx}});
        
        run_test("pattern_2bit_11_sel_high [REQ_SEL_HIGH]", 8'h03, 8'h00, 1'b1, 8'h00);
        run_test("pattern_2bit_11_sel_low [REQ_SEL_LOW]", 8'h03, 8'h00, 1'b0, 8'h03);
        run_test("pattern_2bit_11_default_equal [REQ_DEFAULT_EQUAL_INPUTS]", 8'h03, 8'h03, 1'bx, 8'h03);
        run_test("pattern_2bit_11_default_unequal [REQ_DEFAULT_UNEQUAL_INPUTS]", 8'h03, 8'h00, 1'bx, {SIZE{1'bx}});
        
        // Test with all possible 4-bit patterns
        run_test("pattern_4bit_0_sel_high [REQ_SEL_HIGH]", 8'h00, 8'h0F, 1'b1, 8'h0F);
        run_test("pattern_4bit_0_sel_low [REQ_SEL_LOW]", 8'h00, 8'h0F, 1'b0, 8'h00);
        run_test("pattern_4bit_0_default_equal [REQ_DEFAULT_EQUAL_INPUTS]", 8'h00, 8'h00, 1'bx, 8'h00);
        run_test("pattern_4bit_0_default_unequal [REQ_DEFAULT_UNEQUAL_INPUTS]", 8'h00, 8'h0F, 1'bx, {SIZE{1'bx}});
        
        run_test("pattern_4bit_5_sel_high [REQ_SEL_HIGH]", 8'h05, 8'h0A, 1'b1, 8'h0A);
        run_test("pattern_4bit_5_sel_low [REQ_SEL_LOW]", 8'h05, 8'h0A, 1'b0, 8'h05);
        run_test("pattern_4bit_5_default_equal [REQ_DEFAULT_EQUAL_INPUTS]", 8'h05, 8'h05, 1'bz, 8'h05);
        run_test("pattern_4bit_5_default_unequal [REQ_DEFAULT_UNEQUAL_INPUTS]", 8'h05, 8'h0A, 1'bx, {SIZE{1'bx}});
        
        run_test("pattern_4bit_A_sel_high [REQ_SEL_HIGH]", 8'h0A, 8'h05, 1'b1, 8'h05);
        run_test("pattern_4bit_A_sel_low [REQ_SEL_LOW]", 8'h0A, 8'h05, 1'b0, 8'h0A);
        run_test("pattern_4bit_A_default_equal [REQ_DEFAULT_EQUAL_INPUTS]", 8'h0A, 8'h0A, 1'bx, 8'h0A);
        run_test("pattern_4bit_A_default_unequal [REQ_DEFAULT_UNEQUAL_INPUTS]", 8'h0A, 8'h05, 1'bz, {SIZE{1'bx}});
        
        run_test("pattern_4bit_F_sel_high [REQ_SEL_HIGH]", 8'h0F, 8'h00, 1'b1, 8'h00);
        run_test("pattern_4bit_F_sel_low [REQ_SEL_LOW]", 8'h0F, 8'h00, 1'b0, 8'h0F);
        run_test("pattern_4bit_F_default_equal [REQ_DEFAULT_EQUAL_INPUTS]", 8'h0F, 8'h0F, 1'bx, 8'h0F);
        run_test("pattern_4bit_F_default_unequal [REQ_DEFAULT_UNEQUAL_INPUTS]", 8'h0F, 8'h00, 1'bx, {SIZE{1'bx}});
        
        // Test with all possible 8-bit patterns (selected representative values)
        run_test("pattern_8bit_00_sel_high [REQ_SEL_HIGH]", 8'h00, 8'hFF, 1'b1, 8'hFF);
        run_test("pattern_8bit_00_sel_low [REQ_SEL_LOW]", 8'h00, 8'hFF, 1'b0, 8'h00);
        run_test("pattern_8bit_00_default_equal [REQ_DEFAULT_EQUAL_INPUTS]", 8'h00, 8'h00, 1'bx, 8'h00);
        run_test("pattern_8bit_00_default_unequal [REQ_DEFAULT_UNEQUAL_INPUTS]", 8'h00, 8'hFF, 1'bx, {SIZE{1'bx}});
        
        run_test("pattern_8bit_55_sel_high [REQ_SEL_HIGH]", 8'h55, 8'hAA, 1'b1, 8'hAA);
        run_test("pattern_8bit_55_sel_low [REQ_SEL_LOW]", 8'h55, 8'hAA, 1'b0, 8'h55);
        run_test("pattern_8bit_55_default_equal [REQ_DEFAULT_EQUAL_INPUTS]", 8'h55, 8'h55, 1'bz, 8'h55);
        run_test("pattern_8bit_55_default_unequal [REQ_DEFAULT_UNEQUAL_INPUTS]", 8'h55, 8'hAA, 1'bx, {SIZE{1'bx}});
        
        run_test("pattern_8bit_AA_sel_high [REQ_SEL_HIGH]", 8'hAA, 8'h55, 1'b1, 8'h55);
        run_test("pattern_8bit_AA_sel_low [REQ_SEL_LOW]", 8'hAA, 8'h55, 1'b0, 8'hAA);
        run_test("pattern_8bit_AA_default_equal [REQ_DEFAULT_EQUAL_INPUTS]", 8'hAA, 8'hAA, 1'bx, 8'hAA);
        run_test("pattern_8bit_AA_default_unequal [REQ_DEFAULT_UNEQUAL_INPUTS]", 8'hAA, 8'h55, 1'bz, {SIZE{1'bx}});
        
        run_test("pattern_8bit_FF_sel_high [REQ_SEL_HIGH]", 8'hFF, 8'h00, 1'b1, 8'h00);
        run_test("pattern_8bit_FF_sel_low [REQ_SEL_LOW]", 8'hFF, 8'h00, 1'b0, 8'hFF);
        run_test("pattern_8bit_FF_default_equal [REQ_DEFAULT_EQUAL_INPUTS]", 8'hFF, 8'hFF, 1'bx, 8'hFF);
        run_test("pattern_8bit_FF_default_unequal [REQ_DEFAULT_UNEQUAL_INPUTS]", 8'hFF, 8'h00, 1'bx, {SIZE{1'bx}});
        
        // Test with random values using $urandom
        for (int i = 0; i < 20; i++) begin
            logic [SIZE-1:0] rand_a, rand_b;
            logic rand_sel;
            rand_a = $urandom;
            rand_b = $urandom;
            rand_sel = $urandom & 1;
            
            // Test with valid sel
            run_test($sformatf("random_test_%0d_sel_high [REQ_SEL_HIGH]", i), 
                    rand_a, rand_b, 1'b1, rand_b);
            run_test($sformatf("random_test_%0d_sel_low [REQ_SEL_LOW]", i), 
                    rand_a, rand_b, 1'b0, rand_a);
            
            // Test with X sel
            if (rand_a == rand_b) begin
                run_test($sformatf("random_test_%0d_sel_x_equal [REQ_DEFAULT_EQUAL_INPUTS]", i), 
                        rand_a, rand_b, 1'bx, rand_a);
            end else begin
                run_test($sformatf("random_test_%0d_sel_x_unequal [REQ_DEFAULT_UNEQUAL_INPUTS]", i), 
                        rand_a, rand_b, 1'bx, {SIZE{1'bx}});
            end
            
            // Test with Z sel
            if (rand_a == rand_b) begin
                run_test($sformatf("random_test_%0d_sel_z_equal [REQ_DEFAULT_EQUAL_INPUTS]", i), 
                        rand_a, rand_b, 1'bz, rand_a);
            end else begin
                run_test($sformatf("random_test_%0d_sel_z_unequal [REQ_DEFAULT_UNEQUAL_INPUTS]", i), 
                        rand_a, rand_b, 1'bz, {SIZE{1'bx}});
            end
        end
        
        // Test with different SIZE parameter (using a separate instance)
        // This is done in a separate test module or by reconfiguring
        // For now, we'll just verify the current SIZE works correctly
        
        // Final summary
        $display("Total tests executed: %0d", test_count);
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
