`timescale 1ns/1ps

module tb_dffr_async;

    // Parameters
    parameter SIZE = 4;
    
    // DUT signals
    logic [SIZE-1:0] din;
    logic            clk;
    logic            rst;
    logic [SIZE-1:0] q;
    logic            se;
    logic [SIZE-1:0] si;
    logic [SIZE-1:0] so;
    
    // Expected values
    logic [SIZE-1:0] expected_q;
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
    // DUT instantiation
    dffr_async #(.SIZE(SIZE)) dut (
        .din(din),
        .clk(clk),
        .rst(rst),
        .q(q),
        .se(se),
        .si(si),
        .so(so)
    );
    
    // Task to check outputs
    task check_outputs(input string test_name);
        begin
            if (q !== expected_q) begin
                $fatal(1, "FAIL: %s - q mismatch. Expected %0h, got %0h", test_name, expected_q, q);
            end
            if (so !== expected_q) begin
                $fatal(1, "FAIL: %s - so mismatch. Expected %0h, got %0h", test_name, expected_q, so);
            end
        end
    endtask
    
    // Task to apply reset
    task apply_reset();
        begin
            rst = 1;
            #10;
            expected_q = 0;
            check_outputs("Reset");
            rst = 0;
            #5;
        end
    endtask
    
    // Task to apply clock edge and wait for DUT to settle
    // Sample outputs on the falling edge to avoid race conditions
    task apply_clock();
        begin
            @(posedge clk);
            @(negedge clk);  // Wait for full clock cycle to ensure DUT output settles
            #1;  // Additional delay for safety
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        din = 0;
        rst = 0;
        se = 0;
        si = 0;
        expected_q = 0;
        
        // Wait for initial stabilization
        #10;
        
        // Test 1: Initial reset
        $display("Test 1: Initial reset");
        apply_reset();
        
        // Test 2: Normal data load
        $display("Test 2: Normal data load");
        din = 4'hA;
        #1;  // Ensure din is stable before clock edge
        apply_clock();
        expected_q = 4'hA;
        check_outputs("Normal data load");
        
        // Test 3: Another data load
        $display("Test 3: Another data load");
        din = 4'h5;
        #1;
        apply_clock();
        expected_q = 4'h5;
        check_outputs("Second data load");
        
        // Test 4: Scan mode data load
        $display("Test 4: Scan mode data load");
        se = 1;
        si = 4'hC;
        #1;
        apply_clock();
        expected_q = 4'hC;
        check_outputs("Scan mode load");
        
        // Test 5: Scan mode with different data
        $display("Test 5: Scan mode with different data");
        si = 4'h3;
        #1;
        apply_clock();
        expected_q = 4'h3;
        check_outputs("Scan mode second load");
        
        // Test 6: Back to normal mode
        $display("Test 6: Back to normal mode");
        se = 0;
        din = 4'h7;
        #1;
        apply_clock();
        expected_q = 4'h7;
        check_outputs("Normal mode after scan");
        
        // Test 7: Asynchronous reset during normal operation
        $display("Test 7: Asynchronous reset during normal operation");
        rst = 1;
        #5;
        expected_q = 0;
        check_outputs("Async reset during normal");
        rst = 0;
        #5;
        
        // Test 8: Asynchronous reset during scan mode
        $display("Test 8: Asynchronous reset during scan mode");
        se = 1;
        si = 4'hF;
        #1;
        apply_clock();
        expected_q = 4'hF;
        check_outputs("Scan load before reset");
        
        rst = 1;
        #5;
        expected_q = 0;
        check_outputs("Async reset during scan");
        rst = 0;
        #5;
        
        // Test 9: Reset with no clock edge
        $display("Test 9: Reset with no clock edge");
        se = 0;
        din = 4'h2;
        #1;
        apply_clock();
        expected_q = 4'h2;
        check_outputs("Data before reset");
        
        rst = 1;
        #3;
        expected_q = 0;
        check_outputs("Reset without clock");
        rst = 0;
        #5;
        
        // Test 10: Multiple clock cycles with same data
        $display("Test 10: Multiple clock cycles with same data");
        din = 4'h9;
        #1;
        apply_clock();
        expected_q = 4'h9;
        check_outputs("First cycle");
        apply_clock();
        check_outputs("Second cycle same data");
        
        // Test 11: All zeros
        $display("Test 11: All zeros");
        din = 4'h0;
        #1;
        apply_clock();
        expected_q = 4'h0;
        check_outputs("All zeros");
        
        // Test 12: All ones
        $display("Test 12: All ones");
        din = 4'hF;
        #1;
        apply_clock();
        expected_q = 4'hF;
        check_outputs("All ones");
        
        // Test 13: Reset at clock edge (priority check)
        $display("Test 13: Reset at clock edge (priority check)");
        din = 4'h6;
        rst = 1;
        #1;
        apply_clock();
        expected_q = 0;
        check_outputs("Reset priority over data");
        rst = 0;
        #5;
        
        // Test 14: Scan enable with reset deasserted
        $display("Test 14: Scan enable with reset deasserted");
        se = 1;
        si = 4'hB;
        #1;
        apply_clock();
        expected_q = 4'hB;
        check_outputs("Scan mode with reset deasserted");
        
        // Test 15: Reset during scan mode with clock
        $display("Test 15: Reset during scan mode with clock");
        rst = 1;
        #1;
        apply_clock();
        expected_q = 0;
        check_outputs("Reset during scan with clock");
        rst = 0;
        se = 0;
        #5;
        
        // Test 16: Final reset to clean state
        $display("Test 16: Final reset");
        apply_reset();
        
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
