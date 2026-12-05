`timescale 1ns/1ps

module tb_REQ_HORIZONTAL_COUNTER_RESET;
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
            
            // Check VGA_HS is deasserted (high)
            if (VGA_HS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] VGA_HS not deasserted (expected 1, got %b)", VGA_HS);
            end
            
            // Check read_addr is 0 (hc cleared to 0)
            if (read_addr !== 11'b0) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] read_addr not 0 after reset (got %0d)", read_addr);
            end
        end
    endtask
    
    // Task to verify vsenable is cleared by checking hc doesn't increment
    task check_vsenable_cleared;
        begin
            reg [10:0] addr_before;
            reg [10:0] addr_after;
            
            // Release reset
            reset_n = 1;
            
            // Wait for one clock edge
            @(negedge clk_50);
            
            // Sample read_addr before
            addr_before = read_addr;
            
            // Wait for another clock edge
            @(negedge clk_50);
            
            // Sample read_addr after
            addr_after = read_addr;
            
            // If vsenable was cleared, hc should increment normally
            // (hc increments each clock cycle when not in reset)
            // We can't directly check vsenable, but we can verify hc increments
            // This indirectly confirms vsenable is functioning
            if (addr_after !== (addr_before + 1)) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] hc did not increment after reset release (before=%0d, after=%0d)", addr_before, addr_after);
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
        
        // Test reset active
        check_reset_active();
        
        // Verify vsenable is cleared by checking hc increments after reset release
        check_vsenable_cleared();
        
        // Re-apply reset and verify again to ensure consistency
        reset_n = 0;
        @(negedge clk_50);
        @(negedge clk_50);
        
        if (VGA_HS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] VGA_HS not deasserted after second reset");
        end
        if (read_addr !== 11'b0) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] read_addr not 0 after second reset");
        end
        
        // All checks passed
        $display("PASS: [REQ_HORIZONTAL_COUNTER_RESET]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] Test timeout");
    end

endmodule
