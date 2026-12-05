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
    reg prev_VGA_VS;
    reg [10:0] read_addr_at_reset;
    integer stable_cycles;
    integer vs_edges;
    integer last_vs_edge_count;
    integer current_vs_period;
    integer expected_vs_period;
    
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
            
            // Verify VGA_HS remains stable during reset
            prev_VGA_HS = VGA_HS;
            repeat (10) begin
                @(posedge clk_50);
                #1;
                if (VGA_HS !== prev_VGA_HS) begin
                    $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] VGA_HS toggling during reset - clk_25 not cleared");
                end
            end
            
            // Verify VGA_VS remains stable during reset
            prev_VGA_VS = VGA_VS;
            repeat (10) begin
                @(posedge clk_50);
                #1;
                if (VGA_VS !== prev_VGA_VS) begin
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
            
            // Wait for a few clock cycles to allow initialization
            repeat (5) @(posedge clk_50);
            #1;
            
            // Verify VGA_HS period to verify proper clock division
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
            
            // Verify VGA_VS period (should be 525 lines * 800 clk_25 cycles = 420000 clk_25 cycles)
            // = 840000 clk_50 cycles
            expected_vs_period = 840000;
            tolerance = 10;
            
            // Wait for first VGA_VS edge
            prev_VGA_VS = VGA_VS;
            clk_50_count = 0;
            while (VGA_VS === prev_VGA_VS) begin
                @(posedge clk_50);
                #1;
                clk_50_count = clk_50_count + 1;
                if (clk_50_count > 900000) begin
                    $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] No VGA_VS transition after reset release");
                end
            end
            
            // Measure one VS period
            vs_edges = 0;
            last_vs_edge_count = clk_50_count;
            prev_VGA_VS = VGA_VS;
            
            // Measure 2 complete periods (4 edges)
            while (vs_edges < 4) begin
                @(posedge clk_50);
                #1;
                clk_50_count = clk_50_count + 1;
                
                if (VGA_VS !== prev_VGA_VS) begin
                    if (vs_edges > 0) begin
                        current_vs_period = clk_50_count - last_vs_edge_count;
                        if ((current_vs_period < (expected_vs_period - tolerance)) || 
                            (current_vs_period > (expected_vs_period + tolerance))) begin
                            $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] VGA_VS period %0d not within %0d +/- %0d clk_50 cycles", 
                                   current_vs_period, expected_vs_period, tolerance);
                        end
                    end
                    last_vs_edge_count = clk_50_count;
                    prev_VGA_VS = VGA_VS;
                    vs_edges = vs_edges + 1;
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
        vs_edges = 0;
        prev_VGA_HS = 0;
        prev_VGA_VS = 0;
        read_addr_at_reset = 0;
        stable_cycles = 0;
        last_hs_edge_count = 0;
        last_vs_edge_count = 0;
        current_hs_period = 0;
        current_vs_period = 0;
        expected_period = 0;
        expected_vs_period = 0;
        tolerance = 0;
        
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
        #2000000;
        $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] Testbench timeout");
    end

endmodule
