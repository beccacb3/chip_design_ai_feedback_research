`timescale 1ns/1ps

// ===== Requirement Group: REQ_HORIZONTAL_COUNTER_RESET =====
module tb_REQ_HORIZONTAL_COUNTER_RESET;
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
    
    // Testbench local signals
    reg [10:0] expected_hc;
    reg expected_vsenable;
    reg expected_vga_hs;
    
    // Task to check reset behavior
    task check_reset_state;
        input [10:0] expected_hc_val;
        input expected_vsenable_val;
        input expected_vga_hs_val;
        begin
            // Sample after clock edge to avoid races
            @(negedge clk_50);
            if (dut.hc !== expected_hc_val) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] hc = %0d, expected %0d", dut.hc, expected_hc_val); end
            end
            if (dut.vsenable !== expected_vsenable_val) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] vsenable = %0b, expected %0b", dut.vsenable, expected_vsenable_val); end
            end
            if (VGA_HS !== expected_vga_hs_val) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] VGA_HS = %0b, expected %0b", VGA_HS, expected_vga_hs_val); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize inputs
        reset_n = 0;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;
        
        // Wait for reset to take effect
        #50;
        
        // Check reset state
        check_reset_state(11'd0, 1'b0, 1'b1);
        
        // Keep reset active and check multiple clock cycles
        repeat (5) begin
            @(negedge clk_50);
            check_reset_state(11'd0, 1'b0, 1'b1);
        end
        
        // Test with reset released
        reset_n = 1;
        #20;
        
        // Verify counter starts incrementing after reset release
        @(negedge clk_50);
        if (dut.hc !== 11'd1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] hc did not increment after reset release, hc = %0d", dut.hc); end
        end
        
        // Re-apply reset to verify it clears counter again
        reset_n = 0;
        #50;
        
        // Check reset state again
        check_reset_state(11'd0, 1'b0, 1'b1);
        
        // Verify counter remains at 0 while reset is held
        repeat (3) begin
            @(negedge clk_50);
            check_reset_state(11'd0, 1'b0, 1'b1);
        end
        
        // All checks passed
        $display("PASS: [REQ_HORIZONTAL_COUNTER_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_LED_STATUS_OUTPUT =====
module tb_REQ_LED_STATUS_OUTPUT;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic reset_n;
    logic clk_50;
    logic [8:0] SW;
    logic [2:0] pixel;
    logic [2:0] read_data;
    logic [3:0] VGA_R;
    logic [3:0] VGA_G;
    logic [3:0] VGA_B;
    logic [9:0] LEDR;
    logic VGA_VS;
    logic VGA_HS;
    logic [10:0] read_addr;
    
    // Clock generation
    initial clk_50 = 0;
    always #10 clk_50 = ~clk_50; // 50MHz clock
    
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
    
    // Test task to check LEDR output
    task check_ledr(input [8:0] sw_value, input reset_value, input string scenario);
        begin
            // Set inputs
            SW = sw_value;
            reset_n = reset_value;
            
            // Wait for clock edge and settle
            @(posedge clk_50);
            #1; // Small delay to avoid race conditions
            
            // Check LEDR[8:0] mirrors SW[8:0]
            if (LEDR[8:0] !== sw_value) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] %s: LEDR[8:0] = %0h, expected %0h (SW mirror)", 
                       scenario, LEDR[8:0], sw_value); end
            end
            
            // Check LEDR[9] reflects reset_n
            if (LEDR[9] !== reset_value) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] %s: LEDR[9] = %0b, expected %0b (reset mirror)", 
                       scenario, LEDR[9], reset_value); end
            end
        end
    endtask
    
    // Test procedure
    initial begin
        // Initialize inputs
        reset_n = 0;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;
        
        // Wait for reset to settle
        #100;
        
        // Test 1: Reset active (reset_n = 0), all switches off
        check_ledr(9'b000000000, 1'b0, "reset_status");
        
        // Test 2: Reset active, all switches on
        check_ledr(9'b111111111, 1'b0, "reset_status");
        
        // Test 3: Reset inactive (reset_n = 1), all switches off
        check_ledr(9'b000000000, 1'b1, "switch_status");
        
        // Test 4: Reset inactive, all switches on
        check_ledr(9'b111111111, 1'b1, "switch_status");
        
        // Test 5: Reset inactive, alternating pattern
        check_ledr(9'b101010101, 1'b1, "switch_status");
        
        // Test 6: Reset inactive, reverse alternating pattern
        check_ledr(9'b010101010, 1'b1, "switch_status");
        
        // Test 7: Reset inactive, random pattern
        check_ledr(9'b110011001, 1'b1, "switch_status");
        
        // Test 8: Reset inactive, another random pattern
        check_ledr(9'b001100110, 1'b1, "switch_status");
        
        // Test 9: Reset active with switches set
        check_ledr(9'b101010101, 1'b0, "reset_status");
        
        // Test 10: Reset inactive, all switches off (final check)
        check_ledr(9'b000000000, 1'b1, "switch_status");
        
        // All tests passed
        $display("PASS: [REQ_LED_STATUS_OUTPUT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] Testbench timeout"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module vga_controller_combined_tb;
    tb_REQ_HORIZONTAL_COUNTER_RESET u_REQ_HORIZONTAL_COUNTER_RESET();
    tb_REQ_LED_STATUS_OUTPUT u_REQ_LED_STATUS_OUTPUT();

    initial begin
        wait (u_REQ_HORIZONTAL_COUNTER_RESET.__req_done && u_REQ_LED_STATUS_OUTPUT.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
