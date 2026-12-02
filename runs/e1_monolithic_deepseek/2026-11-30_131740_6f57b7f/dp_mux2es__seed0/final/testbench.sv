`timescale 1ns/1ps

module tb_dp_mux2es;
    parameter SIZE = 8;
    
    // DUT signals
    logic [SIZE-1:0] in0, in1, dout;
    logic sel;
    
    // Testbench variables
    int errors = 0;
    
    // DUT instantiation
    dp_mux2es #(.SIZE(SIZE)) dut (
        .dout(dout),
        .in0(in0),
        .in1(in1),
        .sel(sel)
    );
    
    // Task to check output
    task automatic check_output;
        input [SIZE-1:0] expected;
        input string test_name;
        begin
            #1; // Small delay for combinational logic to settle
            if (dout !== expected) begin
                $display("FAIL: %s - Expected %h, got %h", test_name, expected, dout);
                $fatal(1, "FAIL: %s", test_name);
            end
        end
    endtask
    
    // Task to test normal operation
    task automatic test_normal;
        input [SIZE-1:0] test_in0;
        input [SIZE-1:0] test_in1;
        input test_sel;
        input string test_name;
        begin
            in0 = test_in0;
            in1 = test_in1;
            sel = test_sel;
            #1; // Allow inputs to settle
            
            if (test_sel == 1'b0)
                check_output(test_in0, test_name);
            else if (test_sel == 1'b1)
                check_output(test_in1, test_name);
        end
    endtask
    
    // Task to test default case (sel = X)
    task automatic test_sel_x;
        input [SIZE-1:0] test_in0;
        input [SIZE-1:0] test_in1;
        input string test_name;
        begin
            in0 = test_in0;
            in1 = test_in1;
            sel = 1'bx;
            #1;
            
            if (test_in0 == test_in1)
                check_output(test_in0, test_name);
            else
                check_output({SIZE{1'bx}}, test_name);
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting dp_mux2es testbench");
        
        // Test 1: Basic functionality with various data patterns
        $display("Test 1: Basic functionality");
        test_normal(8'h00, 8'hFF, 1'b0, "sel=0, in0=00, in1=FF");
        test_normal(8'h00, 8'hFF, 1'b1, "sel=1, in0=00, in1=FF");
        test_normal(8'hAA, 8'h55, 1'b0, "sel=0, in0=AA, in1=55");
        test_normal(8'hAA, 8'h55, 1'b1, "sel=1, in0=AA, in1=55");
        test_normal(8'hFF, 8'h00, 1'b0, "sel=0, in0=FF, in1=00");
        test_normal(8'hFF, 8'h00, 1'b1, "sel=1, in0=FF, in1=00");
        
        // Test 2: Same inputs on both ports
        $display("Test 2: Same inputs");
        test_normal(8'h12, 8'h12, 1'b0, "sel=0, same inputs");
        test_normal(8'h12, 8'h12, 1'b1, "sel=1, same inputs");
        test_normal(8'hAB, 8'hAB, 1'b0, "sel=0, same inputs AB");
        test_normal(8'hAB, 8'hAB, 1'b1, "sel=1, same inputs AB");
        
        // Test 3: Boundary values
        $display("Test 3: Boundary values");
        test_normal(8'h00, 8'h00, 1'b0, "sel=0, all zeros");
        test_normal(8'h00, 8'h00, 1'b1, "sel=1, all zeros");
        test_normal(8'hFF, 8'hFF, 1'b0, "sel=0, all ones");
        test_normal(8'hFF, 8'hFF, 1'b1, "sel=1, all ones");
        
        // Test 4: Alternating patterns
        $display("Test 4: Alternating patterns");
        test_normal(8'h55, 8'hAA, 1'b0, "sel=0, alternating");
        test_normal(8'h55, 8'hAA, 1'b1, "sel=1, alternating");
        test_normal(8'h0F, 8'hF0, 1'b0, "sel=0, nibble swap");
        test_normal(8'h0F, 8'hF0, 1'b1, "sel=1, nibble swap");
        
        // Test 5: Default case with sel = X
        $display("Test 5: Default case (sel=X)");
        test_sel_x(8'h00, 8'h00, "sel=X, equal inputs");
        test_sel_x(8'hFF, 8'hFF, "sel=X, equal inputs FF");
        test_sel_x(8'h00, 8'hFF, "sel=X, different inputs");
        test_sel_x(8'hAA, 8'h55, "sel=X, different inputs AA/55");
        
        // Test 6: Random testing
        $display("Test 6: Random testing");
        for (int i = 0; i < 20; i++) begin
            logic [SIZE-1:0] rand_in0, rand_in1;
            logic rand_sel;
            rand_in0 = $random;
            rand_in1 = $random;
            rand_sel = $random & 1;
            
            test_normal(rand_in0, rand_in1, rand_sel, 
                       $sformatf("Random test %0d: in0=%h, in1=%h, sel=%b", 
                                i, rand_in0, rand_in1, rand_sel));
        end
        
        // Test 7: Test with different SIZE parameter
        $display("Test 7: Testing with different SIZE");
        // This test is done through the parameterized instantiation
        // The main DUT uses SIZE=8, but we can verify the parameter works
        // by checking the output width matches
        if ($bits(dout) != SIZE) begin
            $fatal(1, "FAIL: Output width mismatch - expected %0d bits, got %0d", 
                   SIZE, $bits(dout));
        end
        
        // Test 8: Verify all possible sel values with same data
        $display("Test 8: All sel values with same data");
        for (int i = 0; i < 2; i++) begin
            test_normal(8'h3C, 8'h3C, i[0], 
                       $sformatf("sel=%0d, same data 3C", i));
        end
        
        // Test 9: Verify all possible sel values with different data
        $display("Test 9: All sel values with different data");
        for (int i = 0; i < 2; i++) begin
            test_normal(8'hC3, 8'h3C, i[0], 
                       $sformatf("sel=%0d, different data C3/3C", i));
        end
        
        // Test 10: Edge case - single bit SIZE
        $display("Test 10: Single bit SIZE verification");
        // We can't easily test this with the current instantiation,
        // but we can verify the parameter is working correctly
        if (SIZE < 1) begin
            $fatal(1, "FAIL: Invalid SIZE parameter");
        end
        
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Monitor for unexpected X/Z on output
    always @(dout) begin
        if (dout === 'x || dout === 'z) begin
            // Only fail if sel is not X (since default case with different inputs gives X)
            if (sel !== 1'bx) begin
                $fatal(1, "FAIL: Output has X/Z when sel is valid");
            end
        end
    end
    
endmodule
