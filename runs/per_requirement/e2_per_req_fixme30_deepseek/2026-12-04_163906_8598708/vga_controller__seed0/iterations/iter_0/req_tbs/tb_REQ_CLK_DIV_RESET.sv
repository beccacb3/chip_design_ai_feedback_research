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
    
    // Internal clk_25 observation - we need to infer it from behavior
    // Since clk_25 is internal, we'll verify through output behavior
    // The module divides clk_50 by 2, so we can check timing relationships
    
    // Clock generation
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
    
    // Test variables
    integer clk_25_edges;
    integer clk_50_edges;
    time last_clk_25_edge;
    time first_clk_25_edge;
    reg clk_25_observed;
    reg reset_done;
    
    // Task to check reset behavior
    task check_reset_active;
        begin
            // Apply reset
            reset_n = 0;
            SW = 9'h000;
            pixel = 3'b000;
            read_data = 3'b000;
            
            // Wait for a few clock cycles
            repeat (5) @(posedge clk_50);
            
            // After reset, all outputs should be in reset state
            // VGA_HS and VGA_VS should be at their reset values
            // We can't directly observe clk_25, but we can check that
            // the module is in reset state
            if (VGA_HS !== 1'b0 && VGA_VS !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] VGA_HS or VGA_VS not in reset state");
            end
            
            // Check that read_addr is reset
            if (read_addr !== 11'h000) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] read_addr not reset to 0");
            end
            
            // Check VGA outputs are zero
            if (VGA_R !== 4'h0 || VGA_G !== 4'h0 || VGA_B !== 4'h0) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] VGA color outputs not zero during reset");
            end
            
            $display("INFO: [REQ_CLK_DIV_RESET] Reset active check passed");
        end
    endtask
    
    // Task to check clock toggling after reset release
    task check_clock_toggle;
        begin
            integer i;
            time edge_time;
            time prev_edge_time;
            reg prev_clk_50;
            
            // Release reset
            reset_n = 1;
            
            // Wait for a few clock cycles to let the module stabilize
            repeat (2) @(posedge clk_50);
            
            // Now we need to verify that clk_25 toggles on every rising edge of clk_50
            // Since clk_25 is internal, we can verify this by checking that
            // the module's behavior changes at the expected rate
            
            // We'll monitor the VGA_HS signal which is derived from clk_25
            // The horizontal counter should increment on each clk_25 edge
            // We can verify the clock division by checking the timing of VGA_HS changes
            
            // First, let's verify that the module is functioning after reset
            // by checking that VGA_HS eventually toggles (indicating clk_25 is running)
            
            // Wait for VGA_HS to change (this indicates clk_25 is toggling)
            @(posedge VGA_HS);
            @(negedge VGA_HS);
            
            // Now let's verify the clock division more precisely
            // We'll count clk_50 edges between VGA_HS transitions
            // The horizontal period should be consistent
            
            // Reset counters
            clk_50_edges = 0;
            clk_25_edges = 0;
            
            // Wait for a rising edge of VGA_HS
            @(posedge VGA_HS);
            
            // Count clk_50 edges until next VGA_HS rising edge
            fork
                begin
                    // Count clk_50 edges
                    forever begin
                        @(posedge clk_50);
                        clk_50_edges = clk_50_edges + 1;
                    end
                end
                begin
                    // Wait for next VGA_HS rising edge
                    @(posedge VGA_HS);
                    disable fork;
                end
            join
            
            // The number of clk_50 edges should be even (since clk_25 = clk_50/2)
            // and the horizontal period should be consistent
            if (clk_50_edges % 2 != 0) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] Odd number of clk_50 edges in horizontal period");
            end
            
            // Verify that clk_25 toggles on every rising edge of clk_50
            // We can verify this by checking that the module's state changes
            // at the expected rate (every other clk_50 edge)
            
            // Let's do a more direct check by monitoring the read_addr changes
            // read_addr should change on each clk_25 edge (every other clk_50 edge)
            
            // Reset and wait for stable operation
            reset_n = 0;
            repeat (2) @(posedge clk_50);
            reset_n = 1;
            repeat (2) @(posedge clk_50);
            
            // Sample read_addr at each clk_50 rising edge
            // It should change every 2 clk_50 edges (on clk_25 edges)
            reg [10:0] addr_samples [0:3];
            integer sample_count;
            
            sample_count = 0;
            // Sample 4 consecutive clk_50 edges
            for (i = 0; i < 4; i = i + 1) begin
                @(posedge clk_50);
                addr_samples[i] = read_addr;
                sample_count = sample_count + 1;
            end
            
            // Check that read_addr changes at most every 2 samples
            // (indicating clk_25 toggles every 2 clk_50 edges)
            integer changes;
            changes = 0;
            for (i = 1; i < 4; i = i + 1) begin
                if (addr_samples[i] != addr_samples[i-1]) begin
                    changes = changes + 1;
                end
            end
            
            // In 4 samples, we should see at most 2 changes (if clk_25 is divided by 2)
            if (changes > 2) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] read_addr changing too frequently - clk_25 not properly divided");
            end
            
            // Also verify that clk_25 is cleared during reset
            // We can check this by verifying that after reset, the first clk_25 edge
            // occurs at the correct time relative to clk_50
            
            // Apply reset
            reset_n = 0;
            repeat (3) @(posedge clk_50);
            
            // Release reset
            reset_n = 1;
            
            // The first clk_25 edge should occur on the first rising edge of clk_50
            // after reset release (since clk_25 toggles on every clk_50 rising edge)
            // We can verify this by checking that read_addr starts changing
            // on the first clk_50 edge after reset release
            
            // Wait for first clk_50 edge after reset release
            @(posedge clk_50);
            // Capture read_addr
            reg [10:0] addr_after_reset;
            addr_after_reset = read_addr;
            
            // Wait for next clk_50 edge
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
        
        // Additional verification: Check that clk_25 is cleared during reset
        // by verifying the module doesn't advance state during reset
        reset_n = 0;
        repeat (2) @(posedge clk_50);
        
        // Capture state during reset
        reg [10:0] addr_during_reset;
        addr_during_reset = read_addr;
        
        // Wait more clock cycles during reset
        repeat (5) @(posedge clk_50);
        
        // State should not change during reset
        if (read_addr != addr_during_reset) begin
            $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] Module state changing during reset - clk_25 not cleared");
        end
        
        // Final check: After reset release, clk_25 should start toggling
        reset_n = 1;
        repeat (2) @(posedge clk_50);
        
        // Verify module is now advancing
        if (read_addr == addr_during_reset) begin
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
