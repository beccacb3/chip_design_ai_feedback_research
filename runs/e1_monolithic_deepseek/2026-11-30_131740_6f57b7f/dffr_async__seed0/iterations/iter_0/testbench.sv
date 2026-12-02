`timescale 1ns/1ps

module tb_dffr_async;
    parameter SIZE = 4;
    
    // DUT signals
    reg [SIZE-1:0] din;
    reg clk;
    reg rst;
    wire [SIZE-1:0] q;
    reg se;
    reg [SIZE-1:0] si;
    wire [SIZE-1:0] so;
    
    // Expected values
    reg [SIZE-1:0] expected_q;
    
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
    task check_outputs;
        input [SIZE-1:0] expected;
        input [127:0] test_name;
        begin
            if (q !== expected) begin
                $fatal(1, "FAIL: %0s - q = %0h, expected %0h", test_name, q, expected);
            end
            if (so !== expected) begin
                $fatal(1, "FAIL: %0s - so = %0h, expected %0h", test_name, so, expected);
            end
        end
    endtask
    
    // Task to apply clock edge
    task apply_clock;
        begin
            @(posedge clk);
            #1; // Sample after edge
        end
    endtask
    
    // Task to apply reset
    task apply_reset;
        begin
            rst = 1;
            #1;
            expected_q = 0;
            check_outputs(expected_q, "Asynchronous Reset");
            rst = 0;
        end
    endtask
    
    // Task to test normal data operation
    task test_normal_data;
        input [SIZE-1:0] data;
        begin
            se = 0;
            din = data;
            si = {SIZE{1'b0}};
            apply_clock;
            expected_q = data;
            check_outputs(expected_q, "Normal Data Operation");
        end
    endtask
    
    // Task to test scan operation
    task test_scan_data;
        input [SIZE-1:0] data;
        begin
            se = 1;
            si = data;
            din = {SIZE{1'b0}};
            apply_clock;
            expected_q = data;
            check_outputs(expected_q, "Scan Data Operation");
        end
    endtask
    
    // Task to test reset during clock edge
    task test_reset_during_clock;
        begin
            // Setup data
            se = 0;
            din = {SIZE{1'b1}};
            apply_clock;
            expected_q = {SIZE{1'b1}};
            check_outputs(expected_q, "Setup before reset test");
            
            // Assert reset just before clock edge
            rst = 1;
            #1;
            expected_q = 0;
            check_outputs(expected_q, "Reset before clock edge");
            
            // Apply clock while reset is asserted
            apply_clock;
            check_outputs(expected_q, "Reset during clock edge");
            
            // Deassert reset
            rst = 0;
            #1;
            check_outputs(expected_q, "After reset deassertion");
        end
    endtask
    
    // Task to test reset deassertion timing
    task test_reset_deassertion;
        begin
            // Assert reset
            rst = 1;
            #1;
            expected_q = 0;
            check_outputs(expected_q, "Reset asserted");
            
            // Deassert reset and immediately apply data
            rst = 0;
            se = 0;
            din = {SIZE{1'b1}};
            apply_clock;
            expected_q = {SIZE{1'b1}};
            check_outputs(expected_q, "Data after reset deassertion");
        end
    endtask
    
    // Task to test scan out functionality
    task test_scan_out;
        begin
            // Load data through scan
            se = 1;
            si = 4'hA;
            apply_clock;
            expected_q = 4'hA;
            check_outputs(expected_q, "Scan out after scan load");
            
            // Verify so matches q
            if (so !== q) begin
                $fatal(1, "FAIL: so does not match q");
            end
        end
    endtask
    
    // Task to test all zeros and all ones
    task test_boundary_values;
        begin
            // All zeros
            test_normal_data({SIZE{1'b0}});
            
            // All ones
            test_normal_data({SIZE{1'b1}});
            
            // Alternating pattern
            test_normal_data(4'b1010);
            test_normal_data(4'b0101);
        end
    endtask
    
    // Task to test scan mode with reset
    task test_scan_with_reset;
        begin
            // Load scan data
            se = 1;
            si = 4'hF;
            apply_clock;
            expected_q = 4'hF;
            check_outputs(expected_q, "Scan data loaded");
            
            // Assert reset while in scan mode
            rst = 1;
            #1;
            expected_q = 0;
            check_outputs(expected_q, "Reset in scan mode");
            
            // Apply clock while reset asserted
            apply_clock;
            check_outputs(expected_q, "Clock during reset in scan mode");
            
            // Deassert reset
            rst = 0;
            #1;
            check_outputs(expected_q, "Reset deasserted in scan mode");
        end
    endtask
    
    // Task to test multiple clock cycles
    task test_multiple_cycles;
        integer i;
        reg [SIZE-1:0] test_data;
        begin
            // Test multiple normal operations
            for (i = 0; i < 8; i = i + 1) begin
                test_data = i;
                test_normal_data(test_data);
            end
            
            // Test multiple scan operations
            for (i = 0; i < 8; i = i + 1) begin
                test_data = 8 - i;
                test_scan_data(test_data);
            end
        end
    endtask
    
    // Task to test reset priority over scan
    task test_reset_priority;
        begin
            // Setup scan mode with data
            se = 1;
            si = 4'h5;
            din = 4'hA;
            
            // Assert reset
            rst = 1;
            #1;
            expected_q = 0;
            check_outputs(expected_q, "Reset priority over scan");
            
            // Apply clock while reset asserted
            apply_clock;
            check_outputs(expected_q, "Clock with reset and scan");
            
            // Deassert reset
            rst = 0;
            #1;
            check_outputs(expected_q, "After reset deassertion with scan");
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
        
        // Test 1: Initial state after reset
        apply_reset;
        $display("Test 1 PASSED: Initial reset");
        
        // Test 2: Normal data operation
        test_normal_data(4'h1);
        test_normal_data(4'h2);
        test_normal_data(4'h3);
        $display("Test 2 PASSED: Normal data operation");
        
        // Test 3: Scan data operation
        test_scan_data(4'h4);
        test_scan_data(4'h5);
        test_scan_data(4'h6);
        $display("Test 3 PASSED: Scan data operation");
        
        // Test 4: Reset during clock edge
        test_reset_during_clock;
        $display("Test 4 PASSED: Reset during clock edge");
        
        // Test 5: Reset deassertion timing
        test_reset_deassertion;
        $display("Test 5 PASSED: Reset deassertion timing");
        
        // Test 6: Scan out functionality
        test_scan_out;
        $display("Test 6 PASSED: Scan out functionality");
        
        // Test 7: Boundary values
        test_boundary_values;
        $display("Test 7 PASSED: Boundary values");
        
        // Test 8: Scan mode with reset
        test_scan_with_reset;
        $display("Test 8 PASSED: Scan mode with reset");
        
        // Test 9: Multiple clock cycles
        test_multiple_cycles;
        $display("Test 9 PASSED: Multiple clock cycles");
        
        // Test 10: Reset priority over scan
        test_reset_priority;
        $display("Test 10 PASSED: Reset priority over scan");
        
        // Test 11: Random data patterns
        repeat (20) begin
            test_normal_data($random);
        end
        $display("Test 11 PASSED: Random data patterns");
        
        // Test 12: Random scan patterns
        repeat (20) begin
            test_scan_data($random);
        end
        $display("Test 12 PASSED: Random scan patterns");
        
        // Test 13: Reset at random times
        repeat (10) begin
            rst = 1;
            #1;
            expected_q = 0;
            check_outputs(expected_q, "Random reset");
            rst = 0;
            #1;
        end
        $display("Test 13 PASSED: Random resets");
        
        // Test 14: Verify so always matches q
        repeat (10) begin
            test_normal_data($random);
            if (so !== q) begin
                $fatal(1, "FAIL: so does not match q after normal operation");
            end
        end
        $display("Test 14 PASSED: so matches q");
        
        // Final reset check
        apply_reset;
        
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Monitor for unexpected changes
    always @(posedge clk) begin
        if (!rst) begin
            // Check that q updates correctly on clock edge
            #1;
            if (se) begin
                if (q !== si) begin
                    $fatal(1, "FAIL: q = %0h, expected si = %0h on clock edge", q, si);
                end
            end else begin
                if (q !== din) begin
                    $fatal(1, "FAIL: q = %0h, expected din = %0h on clock edge", q, din);
                end
            end
        end
    end
    
    // Timeout
    initial begin
        #10000;
        $fatal(1, "FAIL: Simulation timeout");
    end

endmodule
