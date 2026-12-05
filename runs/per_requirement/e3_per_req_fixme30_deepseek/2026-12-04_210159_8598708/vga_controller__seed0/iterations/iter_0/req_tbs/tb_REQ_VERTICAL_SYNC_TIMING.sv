module tb_REQ_VERTICAL_SYNC_TIMING;
    // DUT interface signals
    logic reset_n;
    logic clk_50;
    logic [8:0] SW;
    logic [2:0] pixel;
    logic [2:0] read_data;
    logic [3:0] VGA_R;
    logic [3:0] VGA_G;
    logic [3:0] VGA_B;
    logic [9:0] LEDR;
    logic VGA_VS;
    logic VGA_HS;
    logic [10:0] read_addr;
    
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
    
    // Testbench signals
    logic clk_25;
    int hc_count;
    int vc_count;
    logic vsenable;
    
    // Clock generation
    initial begin
        clk_50 = 0;
        forever #10 clk_50 = ~clk_50; // 50MHz clock, 20ns period
    end
    
    // Monitor internal signals (derived from DUT behavior)
    always @(posedge clk_50) begin
        clk_25 = ~clk_25;
    end
    
    // Task to check VGA_VS value
    task check_vga_vs(input int expected_vc, input logic expected_vs, input string scenario);
        begin
            if (VGA_VS !== expected_vs) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] %s: vc=%0d, expected VGA_VS=%b, got %b", 
                       scenario, expected_vc, expected_vs, VGA_VS);
            end
        end
    endtask
    
    // Task to check vc reset
    task check_vc_reset(input int expected_vc, input string scenario);
        begin
            // Check that vc resets to 0 after 523
            if (expected_vc != 0) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] %s: expected vc=0, got %0d", 
                       scenario, expected_vc);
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
        clk_25 = 0;
        hc_count = 0;
        vc_count = 0;
        vsenable = 0;
        
        // Reset the DUT
        @(posedge clk_50);
        #1;
        reset_n = 1;
        
        // Wait for reset to complete
        repeat (10) @(posedge clk_50);
        #1;
        
        // Test visible region (vc < 480)
        // Need to advance through horizontal lines to reach various vc values
        // Each horizontal line takes 800 cycles (640 visible + 16 front porch + 96 sync + 48 back porch)
        // But we'll use the DUT's internal counters indirectly through VGA_HS
        
        // First, let's verify initial state (vc=0, visible region)
        check_vga_vs(0, 1'b1, "visible_region");
        
        // Advance through horizontal lines to test different vc values
        // We'll count VGA_HS pulses to track vc progression
        // Each VGA_HS low pulse indicates end of a horizontal line
        
        // Test visible region boundary (vc=479)
        // Need to advance 479 horizontal lines
        for (int line = 0; line < 479; line++) begin
            // Wait for VGA_HS to go low (sync pulse)
            @(negedge VGA_HS);
            // Wait for VGA_HS to go high (end of sync)
            @(posedge VGA_HS);
        end
        
        // Now we should be at vc=479 (last visible line)
        check_vga_vs(479, 1'b1, "visible_region");
        
        // Advance to front porch (vc=480)
        @(negedge VGA_HS);
        @(posedge VGA_HS);
        check_vga_vs(480, 1'b1, "front_porch");
        
        // Test front porch region (480 <= vc < 491)
        for (int vc = 481; vc < 491; vc++) begin
            @(negedge VGA_HS);
            @(posedge VGA_HS);
            check_vga_vs(vc, 1'b1, "front_porch");
        end
        
        // Now at vc=491, should be sync pulse
        @(negedge VGA_HS);
        @(posedge VGA_HS);
        check_vga_vs(491, 1'b0, "sync_pulse");
        
        // Test sync pulse region (491 <= vc < 493)
        @(negedge VGA_HS);
        @(posedge VGA_HS);
        check_vga_vs(492, 1'b0, "sync_pulse");
        
        // Now at vc=493, should be back porch
        @(negedge VGA_HS);
        @(posedge VGA_HS);
        check_vga_vs(493, 1'b1, "back_porch");
        
        // Test back porch region (493 <= vc < 524)
        for (int vc = 494; vc < 524; vc++) begin
            @(negedge VGA_HS);
            @(posedge VGA_HS);
            check_vga_vs(vc, 1'b1, "back_porch");
        end
        
        // Now at vc=523, last back porch count
        check_vga_vs(523, 1'b1, "last_back_porch_count");
        
        // Test frame end: vc should reset to 0 after 523
        @(negedge VGA_HS);
        @(posedge VGA_HS);
        
        // After reset, we should be at vc=0 (visible region)
        check_vga_vs(0, 1'b1, "frame_end");
        
        // Additional check: verify vsenable behavior
        // vsenable should be high when hc reaches 799 (end of line)
        // We can verify this indirectly by checking that vc increments properly
        
        // Test complete frame cycle
        // Advance through one full frame and verify reset
        for (int line = 0; line < 524; line++) begin
            @(negedge VGA_HS);
            @(posedge VGA_HS);
        end
        
        // Should be back at vc=0
        check_vga_vs(0, 1'b1, "frame_end");
        
        // All checks passed
        $display("PASS: [REQ_VERTICAL_SYNC_TIMING]");
        $finish;
    end
    
    // Monitor for unexpected behavior
    always @(posedge clk_50) begin
        // Additional safety checks can be added here if needed
    end
    
endmodule
