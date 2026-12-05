`timescale 1ns/1ps

// ===== Requirement Group: REQ_HORIZONTAL_COUNTER_RESET =====
module tb_REQ_HORIZONTAL_COUNTER_RESET;
    reg __req_done = 1'b0;
    // DUT signals
    reg reset_n;
    reg clk_50;
    reg [8:0] SW;
    reg [2:0] pixel;
    reg [2:0] read_data;
    wire [3:0] VGA_R;
    wire [3:0] VGA_G;
    wire [3:0] VGA_B;
    wire [9:0] LEDR;
    wire VGA_VS;
    wire VGA_HS;
    wire [10:0] read_addr;
    
    // DUT instantiation
    vga_controller dut (
        .reset_n(reset_n),
        .clk_50(clk_50),
        .pixel(pixel),
        .read_data(read_data),
        .SW(SW),
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .LEDR(LEDR),
        .VGA_VS(VGA_VS),
        .VGA_HS(VGA_HS),
        .read_addr(read_addr)
    );
    
    // Clock generation: 50MHz => 20ns period
    initial clk_50 = 0;
    always #10 clk_50 = ~clk_50;
    
    // Task to check reset behavior
    task check_reset_active;
        begin
            // Apply reset
            reset_n = 0;
            SW = 9'b0;
            pixel = 3'b0;
            read_data = 3'b0;
            
            // Wait for a few clock edges to ensure reset propagates
            @(negedge clk_50);
            @(negedge clk_50);
            @(negedge clk_50);
            
            // Check VGA_HS is deasserted (high) - requirement: VGA_HS set to 1
            if (VGA_HS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] VGA_HS not deasserted (expected 1, got %b)", VGA_HS); end
            end
            
            // Check read_addr is 0 (hc cleared to 0) - requirement: hc cleared to 0
            if (read_addr !== 11'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] read_addr not 0 after reset (got %0d)", read_addr); end
            end
            
            // Check VGA_VS is deasserted (high) - indirect check for vsenable cleared
            // When vsenable is cleared, vertical counter should not increment, 
            // and VGA_VS should be in its deasserted state
            if (VGA_VS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] VGA_VS not deasserted (expected 1, got %b)", VGA_VS); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize inputs
        reset_n = 1;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;
        
        // Wait for initial stabilization
        @(negedge clk_50);
        @(negedge clk_50);
        
        // Test reset active - first application
        check_reset_active();
        
        // Release reset and wait for stabilization
        reset_n = 1;
        @(negedge clk_50);
        @(negedge clk_50);
        
        // Re-apply reset and verify again to ensure consistency
        check_reset_active();
        
        // All checks passed
        $display("PASS: [REQ_HORIZONTAL_COUNTER_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_VERTICAL_COUNTER_RESET =====
module tb_REQ_VERTICAL_COUNTER_RESET;
    reg __req_done = 1'b0;
    // DUT interface signals
    reg reset_n;
    reg clk_50;
    reg [8:0] SW;
    reg [2:0] pixel;
    reg [2:0] read_data;
    wire [3:0] VGA_R;
    wire [3:0] VGA_G;
    wire [3:0] VGA_B;
    wire [9:0] LEDR;
    wire VGA_VS;
    wire VGA_HS;
    wire [10:0] read_addr;
    
    // Clock generation
    initial clk_50 = 0;
    always #10 clk_50 = ~clk_50; // 50MHz clock
    
    // DUT instantiation
    vga_controller dut (
        .reset_n(reset_n),
        .clk_50(clk_50),
        .SW(SW),
        .pixel(pixel),
        .read_data(read_data),
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .LEDR(LEDR),
        .VGA_VS(VGA_VS),
        .VGA_HS(VGA_HS),
        .read_addr(read_addr)
    );
    
    // Task to check reset behavior
    task check_reset_behavior;
        begin
            // Apply reset
            reset_n = 0;
            SW = 9'b0;
            pixel = 3'b0;
            read_data = 3'b0;
            
            // Wait for a few clock cycles to ensure reset propagates
            @(negedge clk_50);
            #1;
            
            // Check VGA_VS is deasserted (high)
            if (VGA_VS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS not deasserted (high) during reset, got %b", VGA_VS); end
            end
            
            // Check read_addr is 0 (indirectly verifies vc is cleared)
            if (read_addr !== 11'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] read_addr not cleared during reset, got %0d", read_addr); end
            end
            
            // Wait additional cycles to ensure reset is stable
            repeat (5) @(negedge clk_50);
            #1;
            
            // Check VGA_VS still deasserted
            if (VGA_VS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS not stable high during reset, got %b", VGA_VS); end
            end
            
            // Check read_addr still 0
            if (read_addr !== 11'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] read_addr changed during reset, got %0d", read_addr); end
            end
        end
    endtask
    
    // Task to verify reset release behavior
    task check_reset_release;
        begin
            // Release reset
            reset_n = 1;
            
            // Wait for first clock edge after reset release
            @(negedge clk_50);
            #1;
            
            // After reset release, VGA_VS should still be high initially
            // (it will go low when horizontal counter reaches sync pulse)
            if (VGA_VS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS not high immediately after reset release, got %b", VGA_VS); end
            end
            
            // Check that read_addr starts from 0
            if (read_addr !== 11'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] read_addr not 0 after reset release, got %0d", read_addr); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize inputs
        reset_n = 1;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;
        
        // Wait for initial stabilization
        #50;
        
        // Test 1: Reset active behavior
        check_reset_behavior();
        
        // Test 2: Reset release behavior
        check_reset_release();
        
        // All checks passed
        $display("PASS: [REQ_VERTICAL_COUNTER_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog (set to reasonable value for this test)
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] Test timeout - simulation did not complete"); end
    end

endmodule

// ===== Requirement Group: REQ_LED_STATUS_OUTPUT =====
module tb_REQ_LED_STATUS_OUTPUT;
    reg __req_done = 1'b0;
    // DUT interface signals
    reg reset_n;
    reg clk_50;
    reg [8:0] SW;
    reg [2:0] pixel;
    reg [2:0] read_data;
    wire [3:0] VGA_R;
    wire [3:0] VGA_G;
    wire [3:0] VGA_B;
    wire [9:0] LEDR;
    wire VGA_VS;
    wire VGA_HS;
    wire [10:0] read_addr;
    
    // Testbench local variables
    integer test_count;
    integer i;
    
    // Clock generation: 50MHz -> 20ns period
    initial clk_50 = 0;
    always #10 clk_50 = ~clk_50;
    
    // DUT instantiation
    vga_controller dut (
        .reset_n(reset_n),
        .clk_50(clk_50),
        .pixel(pixel),
        .read_data(read_data),
        .SW(SW),
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .LEDR(LEDR),
        .VGA_VS(VGA_VS),
        .VGA_HS(VGA_HS),
        .read_addr(read_addr)
    );
    
    // Task to check LEDR output
    task check_ledr;
        input [8:0] expected_sw;
        input expected_reset;
        input [9:0] expected_ledr;
        input [127:0] test_name;
        begin
            if (LEDR !== expected_ledr) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] %0s - LEDR mismatch: expected %0h, got %0h (SW=%0h, reset_n=%0b)", 
                       test_name, expected_ledr, LEDR, expected_sw, expected_reset); end
            end
        end
    endtask
    
    // Task to apply stimulus and check
    task test_ledr;
        input [8:0] sw_value;
        input reset_value;
        input [127:0] test_name;
        begin
            // Apply stimulus
            SW = sw_value;
            reset_n = reset_value;
            
            // Wait for outputs to settle (2 clock cycles)
            @(posedge clk_50);
            @(posedge clk_50);
            #1; // Small delay to avoid race conditions
            
            // Check LEDR[8:0] mirrors SW[8:0]
            if (LEDR[8:0] !== sw_value) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] %0s - LEDR[8:0] mismatch: expected %0h, got %0h", 
                       test_name, sw_value, LEDR[8:0]); end
            end
            
            // Check LEDR[9] reflects reset_n
            if (LEDR[9] !== reset_value) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] %0s - LEDR[9] mismatch: expected %0b, got %0b", 
                       test_name, reset_value, LEDR[9]); end
            end
            
            // Full LEDR check
            check_ledr(sw_value, reset_value, {reset_value, sw_value}, test_name);
            
            test_count = test_count + 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        test_count = 0;
        reset_n = 0;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;
        
        // Wait for initial reset
        #100;
        
        // Test 1: Reset active, all switches low
        test_ledr(9'b000000000, 0, "reset_active_sw_all_low");
        
        // Test 2: Reset active, all switches high
        test_ledr(9'b111111111, 0, "reset_active_sw_all_high");
        
        // Test 3: Reset active, alternating pattern
        test_ledr(9'b101010101, 0, "reset_active_sw_alternating");
        
        // Test 4: Reset inactive, all switches low
        test_ledr(9'b000000000, 1, "reset_inactive_sw_all_low");
        
        // Test 5: Reset inactive, all switches high
        test_ledr(9'b111111111, 1, "reset_inactive_sw_all_high");
        
        // Test 6: Reset inactive, alternating pattern
        test_ledr(9'b010101010, 1, "reset_inactive_sw_alternating");
        
        // Test 7: Reset inactive, random patterns
        test_ledr(9'b001100110, 1, "reset_inactive_sw_pattern1");
        test_ledr(9'b110011001, 1, "reset_inactive_sw_pattern2");
        test_ledr(9'b000111000, 1, "reset_inactive_sw_pattern3");
        
        // Test 8: Reset active, random patterns
        test_ledr(9'b111000111, 0, "reset_active_sw_pattern1");
        test_ledr(9'b000111111, 0, "reset_active_sw_pattern2");
        
        // Test 9: Toggle reset while keeping switches constant
        SW = 9'b101101101;
        reset_n = 0;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b101101101) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] toggle_reset - LEDR[8:0] mismatch with reset active"); end
        end
        if (LEDR[9] !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] toggle_reset - LEDR[9] should be 0 with reset active"); end
        end
        
        reset_n = 1;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b101101101) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] toggle_reset - LEDR[8:0] mismatch with reset inactive"); end
        end
        if (LEDR[9] !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] toggle_reset - LEDR[9] should be 1 with reset inactive"); end
        end
        test_count = test_count + 1;
        
        // Test 10: Rapid switch changes
        for (i = 0; i < 10; i = i + 1) begin
            SW = i[8:0];
            reset_n = (i % 2 == 0) ? 0 : 1;
            @(posedge clk_50);
            @(posedge clk_50);
            #1;
            if (LEDR[8:0] !== i[8:0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] rapid_switch_test - LEDR[8:0] mismatch at iteration %0d", i); end
            end
            if (LEDR[9] !== ((i % 2 == 0) ? 0 : 1)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] rapid_switch_test - LEDR[9] mismatch at iteration %0d", i); end
            end
            test_count = test_count + 1;
        end
        
        // Test 11: Boundary values
        test_ledr(9'b000000001, 1, "boundary_sw_lsb_only");
        test_ledr(9'b100000000, 1, "boundary_sw_msb_only");
        test_ledr(9'b000000001, 0, "boundary_sw_lsb_only_reset");
        test_ledr(9'b100000000, 0, "boundary_sw_msb_only_reset");
        
        // Test 12: Verify LEDR[9] independent of SW
        SW = 9'b111111111;
        reset_n = 0;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] ledr9_independent - LEDR[9] should be 0 with reset active"); end
        end
        
        reset_n = 1;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] ledr9_independent - LEDR[9] should be 1 with reset inactive"); end
        end
        test_count = test_count + 1;
        
        // Test 13: Verify LEDR[8:0] independent of reset
        SW = 9'b010101010;
        reset_n = 0;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b010101010) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] ledr8_0_independent - LEDR[8:0] mismatch with reset active"); end
        end
        
        reset_n = 1;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b010101010) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] ledr8_0_independent - LEDR[8:0] mismatch with reset inactive"); end
        end
        test_count = test_count + 1;
        
        // Test 14: All possible single-bit patterns
        for (i = 0; i < 9; i = i + 1) begin
            SW = (9'b1 << i);
            reset_n = 1;
            @(posedge clk_50);
            @(posedge clk_50);
            #1;
            if (LEDR[8:0] !== (9'b1 << i)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] single_bit_test - LEDR[8:0] mismatch for bit %0d", i); end
            end
            if (LEDR[9] !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] single_bit_test - LEDR[9] mismatch for bit %0d", i); end
            end
            test_count = test_count + 1;
        end
        
        // Test 15: Verify stability over multiple clock cycles
        SW = 9'b110011001;
        reset_n = 1;
        for (i = 0; i < 5; i = i + 1) begin
            @(posedge clk_50);
            #1;
            if (LEDR[8:0] !== 9'b110011001) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] stability_test - LEDR[8:0] changed at cycle %0d", i); end
            end
            if (LEDR[9] !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] stability_test - LEDR[9] changed at cycle %0d", i); end
            end
        end
        test_count = test_count + 1;
        
        // Display test summary
        $display("INFO: [REQ_LED_STATUS_OUTPUT] Completed %0d test scenarios", test_count);
        $display("PASS: [REQ_LED_STATUS_OUTPUT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] Simulation timeout"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module vga_controller_combined_tb;
    tb_REQ_HORIZONTAL_COUNTER_RESET u_REQ_HORIZONTAL_COUNTER_RESET();
    tb_REQ_VERTICAL_COUNTER_RESET u_REQ_VERTICAL_COUNTER_RESET();
    tb_REQ_LED_STATUS_OUTPUT u_REQ_LED_STATUS_OUTPUT();

    initial begin
        wait (u_REQ_HORIZONTAL_COUNTER_RESET.__req_done && u_REQ_VERTICAL_COUNTER_RESET.__req_done && u_REQ_LED_STATUS_OUTPUT.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
