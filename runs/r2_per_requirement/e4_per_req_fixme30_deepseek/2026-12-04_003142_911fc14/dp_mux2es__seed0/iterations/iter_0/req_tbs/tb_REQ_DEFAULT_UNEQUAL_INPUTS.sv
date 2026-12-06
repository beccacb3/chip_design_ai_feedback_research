`timescale 1ns / 1ps

module tb_REQ_DEFAULT_UNEQUAL_INPUTS;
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
                $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] %s: Expected %h, got %h", scenario, exp, dout);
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
        $finish;
    end

endmodule
