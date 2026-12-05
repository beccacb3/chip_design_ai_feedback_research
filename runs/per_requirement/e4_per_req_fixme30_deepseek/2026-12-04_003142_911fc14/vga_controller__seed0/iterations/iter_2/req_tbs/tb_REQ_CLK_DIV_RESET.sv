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
            prev_VGA_HS = VGA_HS;
            prev_VGA_VS = VGA_VS;
            
            // Count VGA_HS transitions over multiple line periods
            toggle_count = 0;
            
            // Monitor for 1600 clock cycles (2 full horizontal lines at 25MHz)
            // This directly verifies clk_25 is toggling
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
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] VGA_HS toggled only %0d times in 2 line periods - clk_25 not running", toggle_count);
            end
            
            // Verify VGA_VS is in a valid state
            if (VGA_VS !== 1'b1 && VGA_VS !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] VGA_VS in unknown state");
            end
            
            $display("INFO: [REQ_CLK_DIV_RESET] Clock toggling verified - %0d HS transitions", toggle_count);
        end
    endtask
    
    // Task: Verify read_addr progression in visible region
    task check_read_addr_progression;
        begin
            integer wait_cycles;
            reg [10:0] addr_before;
            reg [10:0] addr_after;
            
            // Wait for visible region (after horizontal sync and back porch)
            // hc counts 0-799, visible region is 0-639
            // We need to wait for hc to reach visible region
            wait_cycles = 0;
            addr_before = read_addr;
            
            // Wait up to 2000 cycles for read_addr to change
            // This accounts for being in blanking period initially
            while (wait_cycles < 2000) begin
                @(posedge clk_50);
                #1;
                wait_cycles = wait_cycles + 1;
                if (read_addr !== addr_before) begin
                    // Found progression - read_addr is changing
                    addr_after = read_addr;
                    // Verify it continues to progress
                    repeat (10) begin
                        @(posedge clk_50);
                        #1;
                        if (read_addr <= addr_after) begin
                            $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] read_addr not incrementing in visible region");
                        end
                        addr_after = read_addr;
                    end
                    $display("INFO: [REQ_CLK_DIV_RESET] read_addr progression verified");
                    return;
                end
            end
            
            // If we get here, read_addr never changed
            $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] read_addr not progressing - clk_25 not toggling");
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
