`timescale 1ns/1ps

module tb_REQ_LED_STATUS_OUTPUT;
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
                $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] %0s - LEDR mismatch: expected %0h, got %0h (SW=%0h, reset_n=%0b)", 
                       test_name, expected_ledr, LEDR, expected_sw, expected_reset);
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
                $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] %0s - LEDR[8:0] mismatch: expected %0h, got %0h", 
                       test_name, sw_value, LEDR[8:0]);
            end
            
            // Check LEDR[9] reflects reset_n
            if (LEDR[9] !== reset_value) begin
                $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] %0s - LEDR[9] mismatch: expected %0b, got %0b", 
                       test_name, reset_value, LEDR[9]);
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
            $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] toggle_reset - LEDR[8:0] mismatch with reset active");
        end
        if (LEDR[9] !== 0) begin
            $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] toggle_reset - LEDR[9] should be 0 with reset active");
        end
        
        reset_n = 1;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b101101101) begin
            $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] toggle_reset - LEDR[8:0] mismatch with reset inactive");
        end
        if (LEDR[9] !== 1) begin
            $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] toggle_reset - LEDR[9] should be 1 with reset inactive");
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
                $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] rapid_switch_test - LEDR[8:0] mismatch at iteration %0d", i);
            end
            if (LEDR[9] !== ((i % 2 == 0) ? 0 : 1)) begin
                $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] rapid_switch_test - LEDR[9] mismatch at iteration %0d", i);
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
            $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] ledr9_independent - LEDR[9] should be 0 with reset active");
        end
        
        reset_n = 1;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 1) begin
            $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] ledr9_independent - LEDR[9] should be 1 with reset inactive");
        end
        test_count = test_count + 1;
        
        // Test 13: Verify LEDR[8:0] independent of reset
        SW = 9'b010101010;
        reset_n = 0;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b010101010) begin
            $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] ledr8_0_independent - LEDR[8:0] mismatch with reset active");
        end
        
        reset_n = 1;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b010101010) begin
            $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] ledr8_0_independent - LEDR[8:0] mismatch with reset inactive");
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
                $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] single_bit_test - LEDR[8:0] mismatch for bit %0d", i);
            end
            if (LEDR[9] !== 1) begin
                $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] single_bit_test - LEDR[9] mismatch for bit %0d", i);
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
                $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] stability_test - LEDR[8:0] changed at cycle %0d", i);
            end
            if (LEDR[9] !== 1) begin
                $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] stability_test - LEDR[9] changed at cycle %0d", i);
            end
        end
        test_count = test_count + 1;
        
        // Display test summary
        $display("INFO: [REQ_LED_STATUS_OUTPUT] Completed %0d test scenarios", test_count);
        $display("PASS: [REQ_LED_STATUS_OUTPUT]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] Simulation timeout");
    end

endmodule
