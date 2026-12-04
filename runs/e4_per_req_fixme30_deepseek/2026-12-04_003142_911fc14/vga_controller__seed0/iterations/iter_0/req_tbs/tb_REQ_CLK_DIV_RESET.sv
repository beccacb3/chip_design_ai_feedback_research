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
    
    // Internal clk_25 observation - we can infer it from VGA_HS behavior
    // but better to check via timing of output changes
    // Since clk_25 is internal, we'll verify through observable behavior
    // The divided clock drives all VGA signal generation
    
    // Clock generation
    localparam CLK_PERIOD = 20; // 50 MHz = 20ns period
    localparam HALF_PERIOD = 10;
    
    // Test control
    integer error_count = 0;
    integer toggle_count = 0;
    reg [3:0] prev_VGA_R;
    reg [3:0] prev_VGA_G;
    reg [3:0] prev_VGA_B;
    reg prev_VGA_HS;
    reg prev_VGA_VS;
    reg [10:0] prev_read_addr;
    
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
    
    // Task to check reset behavior
    task check_reset_active;
        begin
            // Apply reset
            reset_n = 0;
            SW = 9'b0;
            pixel = 3'b0;
            read_data = 3'b0;
            
            // Wait for a few clock cycles
            @(posedge clk_50);
            @(posedge clk_50);
            @(posedge clk_50);
            
            // After reset, all outputs should be initialized
            // Check that VGA outputs are stable (not toggling) during reset
            prev_VGA_R = VGA_R;
            prev_VGA_G = VGA_G;
            prev_VGA_B = VGA_B;
            prev_VGA_HS = VGA_HS;
            prev_VGA_VS = VGA_VS;
            prev_read_addr = read_addr;
            
            // Wait for 2 more clock cycles
            @(posedge clk_50);
            @(posedge clk_50);
            
            // Check outputs haven't changed (clk_25 not toggling)
            if (VGA_R !== prev_VGA_R || VGA_G !== prev_VGA_G || VGA_B !== prev_VGA_B) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] VGA color outputs changed during reset - clk_25 not cleared");
            end
            if (VGA_HS !== prev_VGA_HS || VGA_VS !== prev_VGA_VS) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] Sync signals changed during reset - clk_25 not cleared");
            end
            if (read_addr !== prev_read_addr) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] read_addr changed during reset - clk_25 not cleared");
            end
            
            $display("INFO: [REQ_CLK_DIV_RESET] Reset active - outputs stable");
        end
    endtask
    
    // Task to check clock toggling after reset release
    task check_clock_toggle;
        begin
            // Release reset
            reset_n = 1;
            
            // Wait for reset release to propagate
            @(posedge clk_50);
            #1; // Small delay to avoid race
            
            // Sample initial values after reset release
            prev_VGA_R = VGA_R;
            prev_VGA_G = VGA_G;
            prev_VGA_B = VGA_B;
            prev_VGA_HS = VGA_HS;
            prev_VGA_VS = VGA_VS;
            prev_read_addr = read_addr;
            
            // Wait for 2 clock cycles (should see changes if clk_25 toggling)
            @(posedge clk_50);
            #1;
            @(posedge clk_50);
            #1;
            
            // Check that at least one output has changed
            // This indicates clk_25 is toggling and driving the logic
            if (VGA_R === prev_VGA_R && VGA_G === prev_VGA_G && 
                VGA_B === prev_VGA_B && VGA_HS === prev_VGA_HS && 
                VGA_VS === prev_VGA_VS && read_addr === prev_read_addr) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] No output changes after reset release - clk_25 not toggling");
            end
            
            // Count toggles over multiple clock cycles
            toggle_count = 0;
            prev_VGA_HS = VGA_HS;
            
            // Monitor for 10 clock cycles
            repeat (10) begin
                @(posedge clk_50);
                #1;
                if (VGA_HS !== prev_VGA_HS) begin
                    toggle_count = toggle_count + 1;
                    prev_VGA_HS = VGA_HS;
                end
            end
            
            // VGA_HS should toggle at least once in 10 clock cycles
            // (25MHz clock means HS period is much longer, but counters should advance)
            if (toggle_count == 0) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] VGA_HS never toggled after reset release");
            end
            
            $display("INFO: [REQ_CLK_DIV_RESET] Clock toggling verified - %0d HS transitions in 10 cycles", toggle_count);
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
        
        // Additional verification: check that clk_25 division is correct
        // by observing VGA_HS frequency (should be based on 25MHz clock)
        // VGA_HS period should be 800 * 20ns = 16us (for 640x480 mode)
        // But we can't directly measure clk_25, so we verify through counter behavior
        
        // Verify that read_addr increments (indicating clk_25 is running)
        $display("INFO: [REQ_CLK_DIV_RESET] Verifying read_addr progression");
        prev_read_addr = read_addr;
        #1000; // Wait 1us
        if (read_addr === prev_read_addr) begin
            $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] read_addr not progressing - clk_25 not toggling");
        end
        
        // All checks passed
        $display("PASS: [REQ_CLK_DIV_RESET]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000; // 100us timeout
        $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] Test timeout");
    end

endmodule
