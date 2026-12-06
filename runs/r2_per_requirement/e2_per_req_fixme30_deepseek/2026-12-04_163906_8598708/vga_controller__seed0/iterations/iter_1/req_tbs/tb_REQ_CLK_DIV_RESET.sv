`timescale 1ns/1ps

module tb_REQ_CLK_DIV_RESET;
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
    
    // Clock parameters
    localparam CLK_PERIOD = 20; // 50 MHz = 20ns period
    localparam HALF_PERIOD = 10;
    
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
    
    // Clock generation
    initial begin
        clk_50 = 0;
        forever #HALF_PERIOD clk_50 = ~clk_50;
    end
    
    // Task to check reset active behavior
    task check_reset_active;
        reg [10:0] addr_before;
        reg [10:0] addr_after;
        integer i;
        begin
            // Apply reset
            reset_n = 0;
            SW = 9'h000;
            pixel = 3'b000;
            read_data = 3'b000;
            
            // Wait for a few clock cycles
            repeat (5) @(posedge clk_50);
            
            // Check outputs are in reset state
            if (VGA_HS !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] VGA_HS not in reset state");
            end
            if (VGA_VS !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] VGA_VS not in reset state");
            end
            if (read_addr !== 11'h000) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] read_addr not reset to 0");
            end
            if (VGA_R !== 4'h0 || VGA_G !== 4'h0 || VGA_B !== 4'h0) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] VGA color outputs not zero during reset");
            end
            
            // Verify state doesn't change during reset (clk_25 is cleared)
            addr_before = read_addr;
            repeat (5) @(posedge clk_50);
            addr_after = read_addr;
            
            if (addr_before !== addr_after) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] Module state changing during reset - clk_25 not cleared");
            end
            
            $display("INFO: [REQ_CLK_DIV_RESET] Reset active check passed");
        end
    endtask
    
    // Task to check clock toggling after reset release
    task check_clock_toggle;
        reg [10:0] addr_samples [0:3];
        reg [10:0] addr_after_reset;
        integer i;
        integer changes;
        begin
            // Release reset
            reset_n = 1;
            
            // Wait for a few clock cycles to let the module stabilize
            repeat (2) @(posedge clk_50);
            
            // Verify module starts advancing after reset release
            // Sample read_addr at consecutive clk_50 edges
            for (i = 0; i < 4; i = i + 1) begin
                @(posedge clk_50);
                addr_samples[i] = read_addr;
            end
            
            // Count changes in read_addr
            changes = 0;
            for (i = 1; i < 4; i = i + 1) begin
                if (addr_samples[i] != addr_samples[i-1]) begin
                    changes = changes + 1;
                end
            end
            
            // In 4 samples, we should see at most 2 changes (if clk_25 is divided by 2)
            // This verifies clk_25 toggles on every other clk_50 edge
            if (changes > 2) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] read_addr changing too frequently - clk_25 not properly divided");
            end
            
            // Verify that after reset release, the module advances
            // Apply reset again
            reset_n = 0;
            repeat (3) @(posedge clk_50);
            
            // Capture state during reset
            addr_after_reset = read_addr;
            
            // Release reset
            reset_n = 1;
            
            // Wait for first clk_50 edge after reset release
            @(posedge clk_50);
            
            // Wait for next clk_50 edge - clk_25 should have toggled
            @(posedge clk_50);
            
            // read_addr should have changed (clk_25 toggled)
            if (read_addr == addr_after_reset) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] clk_25 not toggling after reset release");
            end
            
            $display("INFO: [REQ_CLK_DIV_RESET] Clock toggle check passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset_n = 0;
        SW = 9'h000;
        pixel = 3'b000;
        read_data = 3'b000;
        
        // Wait for clock to stabilize
        repeat (2) @(posedge clk_50);
        
        // Test 1: Reset active behavior
        check_reset_active();
        
        // Test 2: Clock toggling after reset release
        check_clock_toggle();
        
        // Final verification: Reset clears clk_25
        reset_n = 0;
        repeat (2) @(posedge clk_50);
        
        // Verify state remains stable during reset
        if (read_addr !== 11'h000) begin
            $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] read_addr not reset to 0");
        end
        
        // Release reset and verify module starts advancing
        reset_n = 1;
        repeat (2) @(posedge clk_50);
        
        if (read_addr === 11'h000) begin
            $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] Module not advancing after reset release");
        end
        
        $display("PASS: [REQ_CLK_DIV_RESET]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] Simulation timeout");
    end

endmodule
