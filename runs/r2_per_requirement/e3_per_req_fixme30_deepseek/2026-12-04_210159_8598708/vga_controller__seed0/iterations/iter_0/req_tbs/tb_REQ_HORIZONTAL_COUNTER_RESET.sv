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
    
    // Test task to check reset behavior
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
            
            // Check VGA_R, VGA_G, VGA_B are 0 (vidon should be 0)
            if (VGA_R !== 4'b0 || VGA_G !== 4'b0 || VGA_B !== 4'b0) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] RGB outputs not 0 after reset");
            end
            
            // Check VGA_VS is deasserted (high)
            if (VGA_VS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] VGA_VS not deasserted (expected 1, got %b)", VGA_VS);
            end
            
            // Check LEDR reflects SW and reset_n (SW=0, reset_n=0 => LEDR[9]=0, LEDR[8:0]=0)
            if (LEDR !== 10'b0) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] LEDR not 0 after reset (got %b)", LEDR);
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
        
        // Additional check: verify vsenable is cleared by checking behavior
        // After reset, release reset and check that hc starts from 0
        reset_n = 1;
        @(negedge clk_50);
        @(negedge clk_50);
        
        // After releasing reset, first clock edge should increment hc from 0
        // We can verify this by checking read_addr after a few cycles
        // But for this requirement, we only need to verify reset behavior
        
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
        #100000;
        $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] Test timeout");
    end

endmodule
