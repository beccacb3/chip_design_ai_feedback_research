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
    
    // Internal signals for checking
    reg [10:0] hc_check;
    reg [10:0] vc_check;
    reg vsenable_check;
    reg vidon_check;
    reg [2:0] vid_data_check;
    reg clk_25_check;
    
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
            
            // Check VGA_VS is deasserted (high)
            if (VGA_VS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS not deasserted during reset, got %b", VGA_VS);
            end
            
            // Check read_addr is 0 (indicates vc is 0)
            if (read_addr !== 11'b0) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] read_addr not 0 during reset, got %b", read_addr);
            end
            
            // Check VGA_HS is deasserted (high)
            if (VGA_HS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_HS not deasserted during reset, got %b", VGA_HS);
            end
            
            // Check color outputs are 0
            if (VGA_R !== 4'b0 || VGA_G !== 4'b0 || VGA_B !== 4'b0) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] Color outputs not 0 during reset");
            end
            
            // Check LEDR reflects SW and reset_n
            if (LEDR !== 10'b0) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] LEDR not 0 during reset, got %b", LEDR);
            end
            
            // Release reset and check vc starts from 0
            reset_n = 1;
            repeat (2) @(posedge clk_50);
            #1;
            
            // After reset release, vc should still be 0 at start
            // Check that read_addr is still 0 (first pixel)
            if (read_addr !== 11'b0) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] read_addr not 0 after reset release, got %b", read_addr);
            end
            
            // Check VGA_VS is still high (not in sync pulse yet)
            if (VGA_VS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS not high after reset release");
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
    
    // Monitor for unexpected behavior
    always @(posedge clk_50) begin
        if (reset_n === 1'b0) begin
            // During reset, all outputs should be stable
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
