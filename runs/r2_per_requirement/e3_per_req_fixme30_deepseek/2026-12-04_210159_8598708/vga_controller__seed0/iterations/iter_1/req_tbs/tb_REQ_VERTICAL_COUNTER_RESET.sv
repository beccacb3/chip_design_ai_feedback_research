`timescale 1ns/1ps

module tb_REQ_VERTICAL_COUNTER_RESET;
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
                $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS not deasserted (high) during reset, got %b", VGA_VS);
            end
            
            // Check read_addr is 0 (indirectly verifies vc is cleared)
            if (read_addr !== 11'b0) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] read_addr not cleared during reset, got %0d", read_addr);
            end
            
            // Wait additional cycles to ensure reset is stable
            repeat (5) @(negedge clk_50);
            #1;
            
            // Check VGA_VS still deasserted
            if (VGA_VS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS not stable high during reset, got %b", VGA_VS);
            end
            
            // Check read_addr still 0
            if (read_addr !== 11'b0) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] read_addr changed during reset, got %0d", read_addr);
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
                $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS not high immediately after reset release, got %b", VGA_VS);
            end
            
            // Check that read_addr starts from 0
            if (read_addr !== 11'b0) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] read_addr not 0 after reset release, got %0d", read_addr);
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
        $finish;
    end
    
    // Timeout watchdog (set to reasonable value for this test)
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] Test timeout - simulation did not complete");
    end

endmodule
