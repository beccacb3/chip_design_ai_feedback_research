`timescale 1ns/1ps

module tb_REQ_DEFAULT_EQUAL_INPUTS;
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
                $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] %s: Expected dout=0x%0h, got 0x%0h", 
                       scenario, expected, dout);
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
        $finish;
    end

endmodule
