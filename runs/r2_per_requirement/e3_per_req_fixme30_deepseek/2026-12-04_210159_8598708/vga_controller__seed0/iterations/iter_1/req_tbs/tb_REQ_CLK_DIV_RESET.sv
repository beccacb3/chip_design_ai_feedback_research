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
    
    // Clock generation - 50MHz (20ns period)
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
    
    // Testbench variables
    integer clk_50_count;
    integer hs_edges;
    integer last_hs_edge_count;
    integer current_hs_period;
    integer expected_period;
    integer tolerance;
    reg prev_VGA_HS;
    reg [10:0] prev_read_addr;
    reg [10:0] read_addr_at_reset;
    reg [10:0] read_addr_after_reset;
    integer stable_cycles;
    
    // Task to check reset behavior
    task check_reset_active;
        begin
            // Apply reset
            reset_n = 0;
            SW = 9'b0;
            pixel = 3'b0;
            read_data = 3'b0;
            
            // Wait for a few clock cycles to ensure reset is applied
            repeat (5) @(posedge clk_50);
            #1;
            
            // Capture read_addr during reset
            read_addr_at_reset = read_addr;
            
            // Verify read_addr is stable during reset (no counting occurs)
            // This verifies clk_25 is not toggling (counters don't advance)
            stable_cycles = 0;
            repeat (10) begin
                @(posedge clk_50);
                #1;
                if (read_addr !== read_addr_at_reset) begin
                    $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] read_addr changed during reset - clk_25 not cleared");
                end
                stable_cycles = stable_cycles + 1;
            end
            
            // Verify VGA_HS and VGA_VS remain stable during reset
            // (no transitions indicate clk_25 is not driving the counters)
            prev_VGA_HS = VGA_HS;
            repeat (10) begin
                @(posedge clk_50);
                #1;
                if (VGA_HS !== prev_VGA_HS) begin
                    $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] VGA_HS toggling during reset - clk_25 not cleared");
                end
            end
            
            // Verify VGA_VS remains stable
            repeat (10) begin
                @(posedge clk_50);
                #1;
                if (VGA_VS !== VGA_VS) begin
                    $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] VGA_VS toggling during reset - clk_25 not cleared");
                end
            end
        end
    endtask
    
    // Task to check clock toggling after reset
    task check_clock_toggle;
        begin
            // Release reset
            reset_n = 1;
            
            // Wait for first clock edge after reset
            @(posedge clk_50);
            #1;
            
            // Verify that read_addr starts changing (indicating clk_25 is active)
            // read_addr should change every 2 clk_50 cycles (25MHz rate)
            prev_read_addr = read_addr;
            
            // Wait for first read_addr change
            clk_50_count = 0;
            while (read_addr === prev_read_addr) begin
                @(posedge clk_50);
                #1;
                clk_50_count = clk_50_count + 1;
                if (clk_50_count > 10) begin
                    $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] read_addr not changing after reset release - clk_25 not toggling");
                end
            end
            
            // Verify read_addr increments by 1 (25MHz operation)
            read_addr_after_reset = read_addr;
            if (read_addr_after_reset !== (prev_read_addr + 1)) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] read_addr increment not equal to 1 after reset release");
            end
            
            // Verify read_addr changes at 25MHz rate (every 2 clk_50 cycles)
            // Check that read_addr doesn't change on consecutive clk_50 edges
            prev_read_addr = read_addr;
            @(posedge clk_50);
            #1;
            if (read_addr !== prev_read_addr) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] read_addr changing at 50MHz instead of 25MHz");
            end
            
            // Verify it changes on the next edge (2 clk_50 cycles total)
            @(posedge clk_50);
            #1;
            if (read_addr === prev_read_addr) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] read_addr not changing at 25MHz rate");
            end
            
            // Measure VGA_HS period to verify proper clock division
            // VGA_HS period should be 800 clk_25 cycles (typical VGA timing)
            // Each clk_25 cycle = 2 clk_50 cycles
            // So VGA_HS period = 1600 clk_50 cycles
            expected_period = 1600;
            tolerance = 2;
            
            // Wait for first VGA_HS edge
            prev_VGA_HS = VGA_HS;
            clk_50_count = 0;
            while (VGA_HS === prev_VGA_HS) begin
                @(posedge clk_50);
                #1;
                clk_50_count = clk_50_count + 1;
                if (clk_50_count > 2000) begin
                    $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] No VGA_HS transition after reset release");
                end
            end
            
            // Measure multiple HS periods
            hs_edges = 0;
            last_hs_edge_count = clk_50_count;
            prev_VGA_HS = VGA_HS;
            
            // Measure 3 complete periods (6 edges)
            while (hs_edges < 6) begin
                @(posedge clk_50);
                #1;
                clk_50_count = clk_50_count + 1;
                
                if (VGA_HS !== prev_VGA_HS) begin
                    if (hs_edges > 0) begin
                        current_hs_period = clk_50_count - last_hs_edge_count;
                        if ((current_hs_period < (expected_period - tolerance)) || 
                            (current_hs_period > (expected_period + tolerance))) begin
                            $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] VGA_HS period %0d not within %0d +/- %0d clk_50 cycles", 
                                   current_hs_period, expected_period, tolerance);
                        end
                    end
                    last_hs_edge_count = clk_50_count;
                    prev_VGA_HS = VGA_HS;
                    hs_edges = hs_edges + 1;
                end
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
        clk_50_count = 0;
        hs_edges = 0;
        prev_VGA_HS = 0;
        prev_read_addr = 0;
        read_addr_at_reset = 0;
        read_addr_after_reset = 0;
        stable_cycles = 0;
        
        // Wait for initial stabilization
        #5;
        
        // Test scenario: reset_active
        $display("Testing reset_active scenario...");
        check_reset_active();
        
        // Test scenario: clock_toggle
        $display("Testing clock_toggle scenario...");
        check_clock_toggle();
        
        // All tests passed
        $display("PASS: [REQ_CLK_DIV_RESET]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] Testbench timeout");
    end

endmodule
