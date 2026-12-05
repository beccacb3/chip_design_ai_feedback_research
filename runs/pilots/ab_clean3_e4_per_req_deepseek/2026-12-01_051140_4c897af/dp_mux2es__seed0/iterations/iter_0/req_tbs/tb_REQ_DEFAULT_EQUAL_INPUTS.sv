`timescale 1ns/1ps

module tb_REQ_DEFAULT_EQUAL_INPUTS;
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
                $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] %s: Expected %h, got %h", scenario, expected, dout);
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
        $finish;
    end

endmodule
