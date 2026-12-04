`timescale 1ns/1ps

module tb_REQ_CLK_DIV_RESET;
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
    
    // Clock period constants
    localparam CLK_PERIOD = 20; // 50 MHz
    localparam HALF_PERIOD = 10;
    
    // Test control variables
    integer toggle_count;
    reg [10:0] prev_read_addr;
    reg [10:0] initial_read_addr;
    reg prev_VGA_HS;
    reg prev_VGA_VS;
    reg [3:0] prev_VGA_R;
    reg [3:0] prev_VGA_G;
    reg [3:0] prev_VGA_B;
    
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
    
    // Task: Check reset active behavior
    task check_reset_active;
        begin
            // Apply reset
            reset_n = 0;
            SW = 9'b0;
            pixel = 3'b0;
            read_data = 3'b0;
            
            // Wait for reset to propagate
            #50;
            
            // Sample outputs during reset
            prev_VGA_R = VGA_R;
            prev_VGA_G = VGA_G;
            prev_VGA_B = VGA_B;
            prev_VGA_HS = VGA_HS;
            prev_VGA_VS = VGA_VS;
            prev_read_addr = read_addr;
            
            // Wait for multiple clock cycles
            repeat (5) begin
                @(posedge clk_50);
                #1;
            end
            
            // Check outputs remain stable during reset
            if (VGA_R !== prev_VGA_R || VGA_G !== prev_VGA_G || 
                VGA_B !== prev_VGA_B) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] VGA color outputs changed during reset");
            end
            if (VGA_HS !== prev_VGA_HS || VGA_VS !== prev_VGA_VS) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] Sync signals changed during reset");
            end
            if (read_addr !== prev_read_addr) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] read_addr changed during reset");
            end
            
            $display("INFO: [REQ_CLK_DIV_RESET] Reset active - outputs stable");
        end
    endtask
    
    // Task: Check clock toggling after reset release
    task check_clock_toggle;
        begin
            // Release reset
            reset_n = 1;
            
            // Wait for reset release to propagate
            @(posedge clk_50);
            #1;
            
            // Sample initial state after reset release
            initial_read_addr = read_addr;
            prev_VGA_HS = VGA_HS;
            prev_VGA_VS = VGA_VS;
            
            // Wait for a full horizontal line period (800 cycles at 25MHz)
            // This ensures we observe counter progression
            repeat (800) begin
                @(posedge clk_50);
                #1;
            end
            
            // Check that read_addr has progressed (indicating clk_25 is running)
            if (read_addr === initial_read_addr) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] read_addr not progressing - clk_25 not toggling");
            end
            
            // Check that VGA_HS has toggled at least once
            // (should have completed at least one full horizontal cycle)
            if (VGA_HS === prev_VGA_HS) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] VGA_HS not toggling - clk_25 not running");
            end
            
            // Verify VGA_VS behavior (should be stable for first frame)
            // VGA_VS period is much longer, so it may not toggle yet
            // But we can verify it's at least initialized
            if (VGA_VS !== 1'b1 && VGA_VS !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] VGA_VS in unknown state");
            end
            
            // Count VGA_HS transitions over multiple line periods
            toggle_count = 0;
            prev_VGA_HS = VGA_HS;
            
            // Monitor for 1600 clock cycles (2 full horizontal lines)
            repeat (1600) begin
                @(posedge clk_50);
                #1;
                if (VGA_HS !== prev_VGA_HS) begin
                    toggle_count = toggle_count + 1;
                    prev_VGA_HS = VGA_HS;
                end
            end
            
            // VGA_HS should toggle at least 2 times (one per line period)
            if (toggle_count < 2) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] VGA_HS toggled only %0d times in 2 line periods", toggle_count);
            end
            
            $display("INFO: [REQ_CLK_DIV_RESET] Clock toggling verified - %0d HS transitions", toggle_count);
        end
    endtask
    
    // Task: Verify read_addr progression in visible region
    task check_read_addr_progression;
        begin
            // Wait for visible region (after horizontal sync and back porch)
            // hc counts 0-799, visible region is 0-639
            // We need to wait for hc to reach visible region
            repeat (200) begin
                @(posedge clk_50);
                #1;
            end
            
            // Sample read_addr
            prev_read_addr = read_addr;
            
            // Wait for a few more cycles
            repeat (10) begin
                @(posedge clk_50);
                #1;
            end
            
            // Check read_addr has incremented
            if (read_addr <= prev_read_addr) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] read_addr not incrementing in visible region");
            end
            
            $display("INFO: [REQ_CLK_DIV_RESET] read_addr progression verified");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize inputs
        reset_n = 0;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;
        
        // Wait for initial stabilization
        #100;
        
        // Test scenario: reset_active
        $display("INFO: [REQ_CLK_DIV_RESET] Testing reset active behavior");
        check_reset_active();
        
        // Test scenario: clock_toggle
        $display("INFO: [REQ_CLK_DIV_RESET] Testing clock toggle after reset release");
        check_clock_toggle();
        
        // Additional verification: read_addr progression
        $display("INFO: [REQ_CLK_DIV_RESET] Verifying read_addr progression");
        check_read_addr_progression();
        
        // All checks passed
        $display("PASS: [REQ_CLK_DIV_RESET]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000; // 200us timeout
        $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] Test timeout");
    end

endmodule
