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
    task automatic check_output(input [SIZE-1:0] expected, input string test_name);
        test_count++;
        if (dout !== expected) begin
            $fatal(1, "FAIL [%s]: Expected %h, got %h", test_name, expected, dout);
        end
    endtask
    
    // Task to apply stimulus and check
    task automatic apply_and_check(
        input [SIZE-1:0] a,
        input [SIZE-1:0] b,
        input bit s,
        input [SIZE-1:0] exp,
        input string test_name
    );
        in0 = a;
        in1 = b;
        sel = s;
        #1; // Small delay for combinational logic to settle
        check_output(exp, test_name);
    endtask
    
    // Task for default case with X/Z selection
    task automatic apply_default_check(
        input [SIZE-1:0] a,
        input [SIZE-1:0] b,
        input logic s,
        input [SIZE-1:0] exp,
        input string test_name
    );
        in0 = a;
        in1 = b;
        sel = s;
        #1;
        check_output(exp, test_name);
    endtask
    
    // Main test sequence
    initial begin
        // Test 1: sel=0, basic selection [REQ_SEL_LOW]
        apply_and_check(8'hAA, 8'hBB, 1'b0, 8'hAA, "REQ_SEL_LOW sel_low");
        
        // Test 2: sel=0, distinct data [REQ_SEL_LOW]
        apply_and_check(8'h12, 8'h34, 1'b0, 8'h12, "REQ_SEL_LOW sel_low_distinct_data");
        
        // Test 3: sel=0, same data [REQ_SEL_LOW]
        apply_and_check(8'h55, 8'h55, 1'b0, 8'h55, "REQ_SEL_LOW sel_low_same_data");
        
        // Test 4: sel=1, basic selection [REQ_SEL_HIGH]
        apply_and_check(8'hAA, 8'hBB, 1'b1, 8'hBB, "REQ_SEL_HIGH sel_high");
        
        // Test 5: sel=1, distinct data [REQ_SEL_HIGH]
        apply_and_check(8'h12, 8'h34, 1'b1, 8'h34, "REQ_SEL_HIGH sel_high_distinct_data");
        
        // Test 6: sel=1, same data [REQ_SEL_HIGH]
        apply_and_check(8'h55, 8'h55, 1'b1, 8'h55, "REQ_SEL_HIGH sel_high_same_data");
        
        // Test 7: default case, equal inputs, sel=1'bx [REQ_DEFAULT_EQUAL_INPUTS]
        apply_default_check(8'hA5, 8'hA5, 1'bx, 8'hA5, "REQ_DEFAULT_EQUAL_INPUTS default_sel_x_equal_inputs");
        
        // Test 8: default case, equal inputs, sel=1'bz [REQ_DEFAULT_EQUAL_INPUTS]
        apply_default_check(8'h5A, 8'h5A, 1'bz, 8'h5A, "REQ_DEFAULT_EQUAL_INPUTS default_sel_z_equal_inputs");
        
        // Test 9: default case, equal inputs, sel=2'b10 (invalid) [REQ_DEFAULT_EQUAL_INPUTS]
        // Note: sel is 1-bit, but we can test with X/Z only
        // This test uses X which is the only undefined state for 1-bit
        apply_default_check(8'hFF, 8'hFF, 1'bx, 8'hFF, "REQ_DEFAULT_EQUAL_INPUTS default_sel_equal_inputs");
        
        // Test 10: default case, unequal inputs, sel=1'bx [REQ_DEFAULT_UNEQUAL_INPUTS]
        apply_default_check(8'hA5, 8'h5A, 1'bx, {SIZE{1'bx}}, "REQ_DEFAULT_UNEQUAL_INPUTS default_sel_x_unequal_inputs");
        
        // Test 11: default case, unequal inputs, sel=1'bz [REQ_DEFAULT_UNEQUAL_INPUTS]
        apply_default_check(8'h12, 8'h34, 1'bz, {SIZE{1'bx}}, "REQ_DEFAULT_UNEQUAL_INPUTS default_sel_z_unequal_inputs");
        
        // Test 12: default case, unequal inputs, sel=1'bx [REQ_DEFAULT_UNEQUAL_INPUTS]
        apply_default_check(8'hFF, 8'h00, 1'bx, {SIZE{1'bx}}, "REQ_DEFAULT_UNEQUAL_INPUTS default_sel_unequal_inputs");
        
        // Test 13: Boundary values with sel=0 [REQ_SEL_LOW]
        apply_and_check(8'h00, 8'hFF, 1'b0, 8'h00, "REQ_SEL_LOW sel_low_boundary_zero");
        apply_and_check(8'hFF, 8'h00, 1'b0, 8'hFF, "REQ_SEL_LOW sel_low_boundary_max");
        
        // Test 14: Boundary values with sel=1 [REQ_SEL_HIGH]
        apply_and_check(8'h00, 8'hFF, 1'b1, 8'hFF, "REQ_SEL_HIGH sel_high_boundary_max");
        apply_and_check(8'hFF, 8'h00, 1'b1, 8'h00, "REQ_SEL_HIGH sel_high_boundary_zero");
        
        // Test 15: Random values with sel=0 [REQ_SEL_LOW]
        apply_and_check(8'h3C, 8'hC3, 1'b0, 8'h3C, "REQ_SEL_LOW sel_low_random");
        
        // Test 16: Random values with sel=1 [REQ_SEL_HIGH]
        apply_and_check(8'h3C, 8'hC3, 1'b1, 8'hC3, "REQ_SEL_HIGH sel_high_random");
        
        // Test 17: All zeros with sel=0 [REQ_SEL_LOW]
        apply_and_check(8'h00, 8'h00, 1'b0, 8'h00, "REQ_SEL_LOW sel_low_all_zero");
        
        // Test 18: All ones with sel=1 [REQ_SEL_HIGH]
        apply_and_check(8'hFF, 8'hFF, 1'b1, 8'hFF, "REQ_SEL_HIGH sel_high_all_ones");
        
        // Test 19: Default case with equal inputs and sel=1'bx [REQ_DEFAULT_EQUAL_INPUTS]
        apply_default_check(8'h00, 8'h00, 1'bx, 8'h00, "REQ_DEFAULT_EQUAL_INPUTS default_sel_x_equal_zero");
        
        // Test 20: Default case with equal inputs and sel=1'bz [REQ_DEFAULT_EQUAL_INPUTS]
        apply_default_check(8'hFF, 8'hFF, 1'bz, 8'hFF, "REQ_DEFAULT_EQUAL_INPUTS default_sel_z_equal_max");
        
        // Test 21: Default case with unequal inputs and sel=1'bx [REQ_DEFAULT_UNEQUAL_INPUTS]
        apply_default_check(8'h00, 8'hFF, 1'bx, {SIZE{1'bx}}, "REQ_DEFAULT_UNEQUAL_INPUTS default_sel_x_unequal_boundary");
        
        // Test 22: Default case with unequal inputs and sel=1'bz [REQ_DEFAULT_UNEQUAL_INPUTS]
        apply_default_check(8'hFF, 8'h00, 1'bz, {SIZE{1'bx}}, "REQ_DEFAULT_UNEQUAL_INPUTS default_sel_z_unequal_boundary");
        
        // Test 23: Alternating pattern with sel=0 [REQ_SEL_LOW]
        apply_and_check(8'hAA, 8'h55, 1'b0, 8'hAA, "REQ_SEL_LOW sel_low_alternating");
        
        // Test 24: Alternating pattern with sel=1 [REQ_SEL_HIGH]
        apply_and_check(8'hAA, 8'h55, 1'b1, 8'h55, "REQ_SEL_HIGH sel_high_alternating");
        
        // Test 25: Default case with equal inputs and sel=1'bx [REQ_DEFAULT_EQUAL_INPUTS]
        apply_default_check(8'h55, 8'h55, 1'bx, 8'h55, "REQ_DEFAULT_EQUAL_INPUTS default_sel_x_equal_alternating");
        
        // Test 26: Default case with unequal inputs and sel=1'bz [REQ_DEFAULT_UNEQUAL_INPUTS]
        apply_default_check(8'hAA, 8'h55, 1'bz, {SIZE{1'bx}}, "REQ_DEFAULT_UNEQUAL_INPUTS default_sel_z_unequal_alternating");
        
        // Test 27: Verify all bits with sel=0 [REQ_SEL_LOW]
        for (int i = 0; i < SIZE; i++) begin
            logic [SIZE-1:0] test_val;
            test_val = (1 << i);
            apply_and_check(test_val, ~test_val, 1'b0, test_val, $sformatf("REQ_SEL_LOW sel_low_bit_%0d", i));
        end
        
        // Test 28: Verify all bits with sel=1 [REQ_SEL_HIGH]
        for (int i = 0; i < SIZE; i++) begin
            logic [SIZE-1:0] test_val;
            test_val = (1 << i);
            apply_and_check(~test_val, test_val, 1'b1, test_val, $sformatf("REQ_SEL_HIGH sel_high_bit_%0d", i));
        end
        
        // Test 29: Default case with equal inputs and sel=1'bx [REQ_DEFAULT_EQUAL_INPUTS]
        for (int i = 0; i < SIZE; i++) begin
            logic [SIZE-1:0] test_val;
            test_val = (1 << i);
            apply_default_check(test_val, test_val, 1'bx, test_val, $sformatf("REQ_DEFAULT_EQUAL_INPUTS default_sel_x_equal_bit_%0d", i));
        end
        
        // Test 30: Default case with unequal inputs and sel=1'bz [REQ_DEFAULT_UNEQUAL_INPUTS]
        for (int i = 0; i < SIZE; i++) begin
            logic [SIZE-1:0] test_val;
            test_val = (1 << i);
            apply_default_check(test_val, ~test_val, 1'bz, {SIZE{1'bx}}, $sformatf("REQ_DEFAULT_UNEQUAL_INPUTS default_sel_z_unequal_bit_%0d", i));
        end
        
        // Test 31: Random stimulus with sel=0 [REQ_SEL_LOW]
        for (int i = 0; i < 10; i++) begin
            logic [SIZE-1:0] a, b;
            a = $random;
            b = $random;
            apply_and_check(a, b, 1'b0, a, $sformatf("REQ_SEL_LOW sel_low_random_%0d", i));
        end
        
        // Test 32: Random stimulus with sel=1 [REQ_SEL_HIGH]
        for (int i = 0; i < 10; i++) begin
            logic [SIZE-1:0] a, b;
            a = $random;
            b = $random;
            apply_and_check(a, b, 1'b1, b, $sformatf("REQ_SEL_HIGH sel_high_random_%0d", i));
        end
        
        // Test 33: Random stimulus with default case and equal inputs [REQ_DEFAULT_EQUAL_INPUTS]
        for (int i = 0; i < 10; i++) begin
            logic [SIZE-1:0] a;
            a = $random;
            apply_default_check(a, a, 1'bx, a, $sformatf("REQ_DEFAULT_EQUAL_INPUTS default_sel_x_equal_random_%0d", i));
        end
        
        // Test 34: Random stimulus with default case and unequal inputs [REQ_DEFAULT_UNEQUAL_INPUTS]
        for (int i = 0; i < 10; i++) begin
            logic [SIZE-1:0] a, b;
            a = $random;
            b = $random;
            if (a != b) begin
                apply_default_check(a, b, 1'bz, {SIZE{1'bx}}, $sformatf("REQ_DEFAULT_UNEQUAL_INPUTS default_sel_z_unequal_random_%0d", i));
            end
        end
        
        // Test 35: Verify default case with sel=1'bx and equal inputs [REQ_DEFAULT_EQUAL_INPUTS]
        apply_default_check(8'hA5, 8'hA5, 1'bx, 8'hA5, "REQ_DEFAULT_EQUAL_INPUTS default_sel_x_equal_final");
        
        // Test 36: Verify default case with sel=1'bz and unequal inputs [REQ_DEFAULT_UNEQUAL_INPUTS]
        apply_default_check(8'hA5, 8'h5A, 1'bz, {SIZE{1'bx}}, "REQ_DEFAULT_UNEQUAL_INPUTS default_sel_z_unequal_final");
        
        $display("ALL TESTS PASSED");
        $display("Total tests executed: %0d", test_count);
        $finish;
    end

endmodule
