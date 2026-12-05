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
    
    // Task to check reset behavior
    task check_reset_behavior;
        begin
            // Apply reset
            reset_n = 0;
            SW = 9'b0;
            pixel = 3'b0;
            read_data = 3'b0;
            
            // Wait for a few clock cycles
            repeat (5) @(posedge clk_50);
            #1; // Sample after clock edge
            
            // Check VGA_VS is deasserted (high) - required by spec
            if (VGA_VS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS not deasserted during reset, got %b", VGA_VS);
            end
            
            // Check read_addr is 0 (indicates vc is 0) - required by spec
            if (read_addr !== 11'b0) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] read_addr not 0 during reset, got %b", read_addr);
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
        #5;
        
        // Run reset behavior check
        check_reset_behavior;
        
        // Additional check: verify vc remains 0 during reset
        // Apply reset again and check over multiple cycles
        reset_n = 0;
        repeat (10) begin
            @(posedge clk_50);
            #1;
            if (read_addr !== 11'b0) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] read_addr changed during reset, got %b", read_addr);
            end
            if (VGA_VS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS not stable high during reset");
            end
        end
        
        // Release reset and verify normal operation starts
        reset_n = 1;
        @(posedge clk_50);
        #1;
        
        // Check that after reset, the first few cycles have correct behavior
        // vc should be 0, so read_addr should be 0 for first pixel
        if (read_addr !== 11'b0) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] read_addr not 0 at start of normal operation");
        end
        
        // Verify VGA_VS is high (not in vertical sync)
        if (VGA_VS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS not high at start of normal operation");
        end
        
        // All checks passed
        $display("PASS: [REQ_VERTICAL_COUNTER_RESET]");
        $finish;
    end
    
    // Monitor for unexpected behavior during reset
    always @(posedge clk_50) begin
        if (reset_n === 1'b0) begin
            // During reset, vc should be 0 (read_addr 0) and VGA_VS high
            if (read_addr !== 11'b0) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] read_addr changed during reset");
            end
            if (VGA_VS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS not high during reset");
            end
        end
    end
    
    // Timeout to prevent infinite simulation
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] Simulation timeout");
    end
    
endmodule
