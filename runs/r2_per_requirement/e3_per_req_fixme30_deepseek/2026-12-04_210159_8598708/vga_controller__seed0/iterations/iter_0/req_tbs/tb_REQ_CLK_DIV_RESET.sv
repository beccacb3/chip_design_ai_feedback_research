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
    
    // Internal clk_25 observation - we can infer it from VGA_HS behavior
    // but better to monitor via internal signal if accessible
    // Since we can't access internal signals, we'll verify through behavior
    // The clk_25 is internal, so we verify its effect on VGA_HS timing
    
    // Clock generation
    initial clk_50 = 0;
    always #10 clk_50 = ~clk_50; // 50MHz clock (20ns period)
    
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
    integer clk_25_expected_count;
    integer hc_cycles;
    reg prev_clk_50;
    reg [10:0] prev_read_addr;
    reg prev_VGA_HS;
    integer hs_edges;
    integer hs_period_count;
    integer last_hs_edge_count;
    integer current_hs_period;
    integer min_period;
    integer max_period;
    integer expected_period;
    integer tolerance;
    
    // Task to check reset behavior
    task check_reset_active;
        begin
            // Apply reset
            reset_n = 0;
            SW = 9'b0;
            pixel = 3'b0;
            read_data = 3'b0;
            
            // Wait for a few clock cycles
            repeat (5) @(posedge clk_50);
            #1;
            
            // After reset, VGA_HS should be at its initial state (0)
            // This verifies clk_25 is cleared (no counting occurs)
            if (VGA_HS !== 0) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] VGA_HS not cleared after reset");
            end
            
            // read_addr should be 0 after reset
            if (read_addr !== 0) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] read_addr not cleared after reset");
            end
            
            // VGA_VS should be 0 after reset
            if (VGA_VS !== 0) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] VGA_VS not cleared after reset");
            end
            
            // Check that no clock toggling occurs (VGA_HS stays constant)
            // Sample at multiple points during reset
            repeat (10) begin
                @(posedge clk_50);
                #1;
                if (VGA_HS !== 0) begin
                    $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] VGA_HS toggling during reset");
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
            
            // Verify that VGA_HS starts toggling (indicating clk_25 is active)
            // The first HS pulse should occur after the horizontal counter reaches 
            // the sync pulse position (typically around 96 cycles of clk_25)
            
            // Count clk_50 edges until first VGA_HS edge
            clk_50_count = 0;
            prev_VGA_HS = VGA_HS;
            
            // Wait for first VGA_HS transition
            while (VGA_HS === prev_VGA_HS) begin
                @(posedge clk_50);
                #1;
                clk_50_count = clk_50_count + 1;
                if (clk_50_count > 2000) begin
                    $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] No VGA_HS transition after reset release");
                end
            end
            
            // First transition should be from 0 to 1 (sync pulse start)
            if (VGA_HS !== 1) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] First VGA_HS transition not to high");
            end
            
            // Now measure the period of VGA_HS to verify 25MHz clock division
            // VGA_HS period should be 800 clk_25 cycles (typical VGA timing)
            // Each clk_25 cycle = 2 clk_50 cycles
            // So VGA_HS period = 1600 clk_50 cycles
            
            expected_period = 1600; // 800 * 2
            tolerance = 2; // Allow small timing variations
            
            // Measure multiple HS periods
            hs_edges = 0;
            last_hs_edge_count = clk_50_count;
            
            // Measure 3 complete periods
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
            
            // Verify that read_addr increments at 25MHz rate (every 2 clk_50 cycles)
            // Sample read_addr at consecutive clk_50 edges
            prev_read_addr = read_addr;
            @(posedge clk_50);
            #1;
            
            // read_addr should change every 2 clk_50 cycles (25MHz)
            // Check that it doesn't change on every clk_50 edge
            if (read_addr === prev_read_addr) begin
                // read_addr didn't change on this edge - this is correct for 25MHz
                // Now check it changes on the next edge
                @(posedge clk_50);
                #1;
                if (read_addr === prev_read_addr) begin
                    $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] read_addr not incrementing at 25MHz rate");
                end
            end else begin
                // read_addr changed on every edge - this would indicate 50MHz operation
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] read_addr incrementing at 50MHz instead of 25MHz");
            end
            
            // Verify read_addr increments by 1 each 25MHz cycle
            // Wait for next change
            prev_read_addr = read_addr;
            while (read_addr === prev_read_addr) begin
                @(posedge clk_50);
                #1;
            end
            if (read_addr !== (prev_read_addr + 1)) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] read_addr increment not equal to 1");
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
