`timescale 1ns/1ps

module tb_REQ_DEFAULT_UNEQUAL_INPUTS;
    // DUT parameters
    parameter SIZE = 4;
    
    // DUT signals
    logic [SIZE-1:0] in0;
    logic [SIZE-1:0] in1;
    logic sel;
    logic [SIZE-1:0] dout;
    
    // Testbench control
    int test_count = 0;
    
    // Instantiate DUT
    dp_mux2es #(.SIZE(SIZE)) dut (
        .dout(dout),
        .in0(in0),
        .in1(in1),
        .sel(sel)
    );
    
    // Task to check output
    task check_output;
        input [SIZE-1:0] expected;
        input string test_name;
        begin
            test_count++;
            if (dout !== expected) begin
                $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] %s - Expected %h, got %h", 
                       test_name, expected, dout);
            end
        end
    endtask
    
    // Task to check x output
    task check_x_output;
        input string test_name;
        logic [SIZE-1:0] expected_x;
        begin
            expected_x = {SIZE{1'bx}};
            test_count++;
            if (dout !== expected_x) begin
                $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] %s - Expected all x's, got %h", 
                       test_name, dout);
            end
        end
    endtask
    
    // Test scenario: default_sel_unequal_inputs
    // sel = 2'b10 (undefined for 1-bit sel, but we test with 2-bit value)
    // Note: sel is 1-bit, so we can only test 0, 1, x, z
    // For 1-bit sel, undefined states are x and z
    task test_default_sel_unequal_inputs;
        begin
            // Test with sel = 1'bx
            in0 = 4'b1010;
            in1 = 4'b0101;
            sel = 1'bx;
            #10;
            check_x_output("default_sel_unequal_inputs (sel=x)");
            
            // Test with sel = 1'bz
            in0 = 4'b1100;
            in1 = 4'b0011;
            sel = 1'bz;
            #10;
            check_x_output("default_sel_unequal_inputs (sel=z)");
        end
    endtask
    
    // Test scenario: default_sel_x_unequal_inputs
    task test_default_sel_x_unequal_inputs;
        begin
            // Test with sel = 1'bx and various unequal inputs
            in0 = 4'b0000;
            in1 = 4'b1111;
            sel = 1'bx;
            #10;
            check_x_output("default_sel_x_unequal_inputs (0 vs F)");
            
            in0 = 4'b1010;
            in1 = 4'b0101;
            sel = 1'bx;
            #10;
            check_x_output("default_sel_x_unequal_inputs (A vs 5)");
            
            in0 = 4'b1110;
            in1 = 4'b0001;
            sel = 1'bx;
            #10;
            check_x_output("default_sel_x_unequal_inputs (E vs 1)");
        end
    endtask
    
    // Test scenario: default_sel_z_unequal_inputs
    task test_default_sel_z_unequal_inputs;
        begin
            // Test with sel = 1'bz and various unequal inputs
            in0 = 4'b0011;
            in1 = 4'b1100;
            sel = 1'bz;
            #10;
            check_x_output("default_sel_z_unequal_inputs (3 vs C)");
            
            in0 = 4'b0101;
            in1 = 4'b1010;
            sel = 1'bz;
            #10;
            check_x_output("default_sel_z_unequal_inputs (5 vs A)");
            
            in0 = 4'b1001;
            in1 = 4'b0110;
            sel = 1'bz;
            #10;
            check_x_output("default_sel_z_unequal_inputs (9 vs 6)");
        end
    endtask
    
    // Additional edge cases
    task test_edge_cases;
        begin
            // Test with all possible unequal input combinations for SIZE=4
            // Using sel = x
            for (int i = 0; i < 16; i++) begin
                for (int j = 0; j < 16; j++) begin
                    if (i != j) begin
                        in0 = i;
                        in1 = j;
                        sel = 1'bx;
                        #1;
                        check_x_output($sformatf("edge_case_x_%0d_%0d", i, j));
                    end
                end
            end
            
            // Test with all possible unequal input combinations for SIZE=4
            // Using sel = z
            for (int i = 0; i < 16; i++) begin
                for (int j = 0; j < 16; j++) begin
                    if (i != j) begin
                        in0 = i;
                        in1 = j;
                        sel = 1'bz;
                        #1;
                        check_x_output($sformatf("edge_case_z_%0d_%0d", i, j));
                    end
                end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_DEFAULT_UNEQUAL_INPUTS tests...");
        
        // Run all test scenarios
        test_default_sel_unequal_inputs();
        test_default_sel_x_unequal_inputs();
        test_default_sel_z_unequal_inputs();
        test_edge_cases();
        
        // All tests passed
        $display("PASS: [REQ_DEFAULT_UNEQUAL_INPUTS]");
        $display("Total checks performed: %0d", test_count);
        $finish;
    end

endmodule
