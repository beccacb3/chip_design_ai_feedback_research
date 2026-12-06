`timescale 1ns / 1ps

module tb_REQ_DEFAULT_EQUAL_INPUTS;
    parameter SIZE = 8;
    
    logic [SIZE-1:0] in0, in1;
    logic sel;
    logic [SIZE-1:0] dout;
    
    // DUT instantiation
    dp_mux2es #(.SIZE(SIZE)) dut (
        .dout(dout),
        .in0(in0),
        .in1(in1),
        .sel(sel)
    );
    
    // Task to check output
    task check_output(input logic [SIZE-1:0] expected, input string scenario);
        if (dout !== expected) begin
            $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] %s: Expected %0h, got %0h", scenario, expected, dout);
        end
    endtask
    
    // Task to run a test scenario
    task run_test(input logic [SIZE-1:0] test_in0, input logic [SIZE-1:0] test_in1, input logic test_sel, input string scenario);
        begin
            in0 = test_in0;
            in1 = test_in1;
            sel = test_sel;
            #10; // Allow combinational logic to settle
            check_output(test_in0, scenario);
        end
    endtask
    
    initial begin
        // Test 1: default_sel_equal_inputs - sel = 2'b10 (undefined state)
        run_test(8'hA5, 8'hA5, 1'b1, "default_sel_equal_inputs_sel_1");
        // Note: sel is 1-bit, so 1'b1 is a valid state. For undefined states, we use x and z.
        
        // Test 2: default_sel_x_equal_inputs - sel = 1'bx
        run_test(8'h3C, 8'h3C, 1'bx, "default_sel_x_equal_inputs");
        
        // Test 3: default_sel_z_equal_inputs - sel = 1'bz
        run_test(8'hF0, 8'hF0, 1'bz, "default_sel_z_equal_inputs");
        
        // Additional test with different equal values
        run_test(8'h00, 8'h00, 1'bx, "default_sel_x_equal_inputs_zero");
        run_test(8'hFF, 8'hFF, 1'bz, "default_sel_z_equal_inputs_max");
        
        // Test with all bits set
        run_test(8'hAA, 8'hAA, 1'bx, "default_sel_x_equal_inputs_aa");
        
        $display("PASS: [REQ_DEFAULT_EQUAL_INPUTS]");
        $finish;
    end
    
endmodule
