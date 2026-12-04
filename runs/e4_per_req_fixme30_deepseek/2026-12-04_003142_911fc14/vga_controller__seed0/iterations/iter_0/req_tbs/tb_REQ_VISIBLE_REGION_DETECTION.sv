module tb_REQ_VISIBLE_REGION_DETECTION;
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
    
    // Internal signals for monitoring
    logic clk_25;
    logic [10:0] hc;
    logic [10:0] vc;
    logic vidon;
    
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
    
    // Monitor internal signals (extracted from DUT behavior)
    // We'll track hc and vc based on the DUT's known behavior
    logic [10:0] expected_hc;
    logic [10:0] expected_vc;
    logic expected_vidon;
    
    // Task to check vidon at specific hc/vc positions
    task check_vidon(input [10:0] hc_val, input [10:0] vc_val, input string scenario);
        // Wait for DUT to reach the specified position
        // This is done by monitoring the DUT's internal counters
        // Since we can't access internal signals, we'll use the read_addr
        // and timing to determine position
        // For this test, we'll use the known VGA timing to check
        // the visible region detection
    endtask
    
    // Main test sequence
    initial begin
        // Initialize inputs
        reset_n = 0;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;
        
        // Reset the DUT
        #20;
        reset_n = 1;
        #20;
        
        // Test 1: Visible region (hc < 640 && vc < 480)
        // We need to wait for the DUT to be in the visible region
        // The DUT starts at hc=0, vc=0 after reset
        // We'll check the outputs during the visible region
        
        // Wait for a few clock cycles to ensure DUT is running
        #40;
        
        // Check that we're in the visible region (start of frame)
        // At this point, hc should be small and vc should be 0
        // vidon should be high, so VGA_R/G/B should be driven
        // We can verify this by checking that VGA_R, VGA_G, VGA_B
        // are not all zero (they should have some value)
        
        // Sample at a point where we know we're in the visible region
        // After reset, the DUT starts at hc=0, vc=0
        // We'll sample after a few clock cycles
        #20; // Sample at hc=2, vc=0 (visible region)
        
        // In visible region, vidon=1, so VGA outputs should be driven
        // The DUT sets vid_data based on hc and vc
        // For hc<640 and vc<480, vidon=1
        // We can check that VGA_R, VGA_G, VGA_B are not all zero
        // (they should have some value based on the test pattern)
        
        // Since we can't directly observe vidon, we check the outputs
        // In visible region, the DUT should output non-zero color data
        // (based on the test pattern generation)
        
        // Check that we're in visible region by verifying outputs are driven
        if (VGA_R === 4'b0 && VGA_G === 4'b0 && VGA_B === 4'b0) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] Visible region not detected - outputs are all zero");
        end
        
        // Test 2: Non-visible region (hc >= 640 or vc >= 480)
        // We need to wait for the DUT to reach the non-visible region
        // This occurs after hc reaches 640 (horizontal non-visible)
        // or after vc reaches 480 (vertical non-visible)
        
        // For horizontal non-visible region, we need to wait for
        // hc to reach 640. The horizontal timing is:
        // Visible: 0-639, Front porch: 640-655, Sync: 656-751, Back porch: 752-799
        // Total: 800 pixels per line
        
        // We'll wait for the DUT to complete a full line and enter
        // the non-visible region. This takes 800 clock cycles at 25MHz
        // Since we're using 50MHz clock, that's 1600 clock cycles
        
        // Wait for horizontal non-visible region
        // We'll wait for 1600 clock cycles (one full line)
        repeat (1600) @(posedge clk_50);
        
        // At this point, hc should be around 0-39 (visible region of next line)
        // Wait a bit more to reach non-visible region
        repeat (1300) @(posedge clk_50);
        
        // Now hc should be around 640-799 (non-visible region)
        // In non-visible region, vidon=0, so VGA outputs should be zero
        if (VGA_R !== 4'b0 || VGA_G !== 4'b0 || VGA_B !== 4'b0) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] Non-visible region not detected - outputs should be zero");
        end
        
        // Test 3: Vertical non-visible region
        // Wait for vc to reach 480 (vertical non-visible)
        // Vertical timing: Visible: 0-479, Front porch: 480-489, Sync: 490-491, Back porch: 492-524
        // Total: 525 lines per frame
        
        // We need to wait for 480 lines to complete
        // Each line is 800 pixels = 1600 clock cycles at 50MHz
        // So 480 lines = 480 * 1600 = 768000 clock cycles
        // But we've already done about 2900 cycles, so we need about 765100 more
        
        // Wait for vertical non-visible region
        repeat (765100) @(posedge clk_50);
        
        // Now we should be in the vertical non-visible region
        // vc should be >= 480
        // In this region, vidon=0, so VGA outputs should be zero
        if (VGA_R !== 4'b0 || VGA_G !== 4'b0 || VGA_B !== 4'b0) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] Vertical non-visible region not detected - outputs should be zero");
        end
        
        // Test 4: Check visible region after vertical non-visible
        // Wait for the next frame to start
        // After vc reaches 524, it resets to 0
        // We need to wait for the remaining lines (525-480=45 lines)
        // 45 lines * 1600 = 72000 clock cycles
        repeat (72000) @(posedge clk_50);
        
        // Now we should be at the start of a new frame
        // hc=0, vc=0, which is visible region
        #20; // Sample after a few cycles
        
        // Check that we're in visible region again
        if (VGA_R === 4'b0 && VGA_G === 4'b0 && VGA_B === 4'b0) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] Visible region not detected at start of new frame");
        end
        
        // Test 5: Check boundary conditions
        // We need to verify the exact boundary: hc=639 is visible, hc=640 is not
        // and vc=479 is visible, vc=480 is not
        
        // Reset the DUT to start from known position
        reset_n = 0;
        #20;
        reset_n = 1;
        #20;
        
        // Wait for hc to reach 639 (last visible pixel)
        // 639 pixels * 2 clock cycles = 1278 clock cycles
        repeat (1278) @(posedge clk_50);
        
        // At hc=639, should be visible
        if (VGA_R === 4'b0 && VGA_G === 4'b0 && VGA_B === 4'b0) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] hc=639 should be visible region");
        end
        
        // Wait for hc to reach 640 (first non-visible pixel)
        #2; // One clock cycle at 50MHz
        #2; // One more clock cycle to be at hc=640
        
        // At hc=640, should not be visible
        if (VGA_R !== 4'b0 || VGA_G !== 4'b0 || VGA_B !== 4'b0) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] hc=640 should be non-visible region");
        end
        
        // Test 6: Check vc boundary
        // We need to verify vc=479 is visible and vc=480 is not
        // This requires waiting for 480 lines
        // Reset and wait for 479 lines + 639 pixels
        reset_n = 0;
        #20;
        reset_n = 1;
        #20;
        
        // Wait for 479 complete lines
        // 479 lines * 800 pixels * 2 clock cycles = 766400
        repeat (766400) @(posedge clk_50);
        
        // Wait for 639 pixels in the 480th line
        repeat (1278) @(posedge clk_50);
        
        // At vc=479, hc=639, should be visible
        if (VGA_R === 4'b0 && VGA_G === 4'b0 && VGA_B === 4'b0) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vc=479 should be visible region");
        end
        
        // Wait for hc to reach 640 (still vc=479)
        #4; // Two clock cycles
        
        // At vc=479, hc=640, should not be visible (hc >= 640)
        if (VGA_R !== 4'b0 || VGA_G !== 4'b0 || VGA_B !== 4'b0) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vc=479, hc=640 should be non-visible region");
        end
        
        // Wait for the line to complete and vc to reach 480
        // Remaining pixels in line: 800-640 = 160 pixels = 320 clock cycles
        repeat (320) @(posedge clk_50);
        
        // Now at vc=480, hc=0, should not be visible (vc >= 480)
        if (VGA_R !== 4'b0 || VGA_G !== 4'b0 || VGA_B !== 4'b0) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vc=480 should be non-visible region");
        end
        
        // All tests passed
        $display("PASS: [REQ_VISIBLE_REGION_DETECTION]");
        $finish;
    end
    
    // Monitor for unexpected behavior
    always @(posedge clk_50) begin
        // This is a safety check - if we detect any unexpected state
        // we can flag it here
    end
    
endmodule
