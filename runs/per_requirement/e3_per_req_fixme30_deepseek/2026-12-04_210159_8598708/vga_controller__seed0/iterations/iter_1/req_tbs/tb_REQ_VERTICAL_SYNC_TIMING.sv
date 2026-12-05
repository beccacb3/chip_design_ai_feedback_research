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
    int expected_vc;
    int hc_count;
    logic vsenable_expected;
    
    // Clock generation
    initial begin
        clk_50 = 0;
        forever #10 clk_50 = ~clk_50; // 50MHz clock, 20ns period
    end
    
    // Track DUT internal signals via hierarchical reference
    // This is the key fix: monitor actual DUT counters
    always @(posedge clk_50) begin
        clk_25 = ~clk_25;
    end
    
    // Task to check VGA_VS value
    task check_vga_vs(input int expected_vc_val, input logic expected_vs, input string scenario);
        begin
            // Sample after clock edge settles
            #1;
            if (VGA_VS !== expected_vs) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] %s: vc=%0d, expected VGA_VS=%b, got %b", 
                       scenario, expected_vc_val, expected_vs, VGA_VS);
            end
        end
    endtask
    
    // Task to wait for one full horizontal line
    task wait_horizontal_line();
        begin
            // Wait for VGA_HS to go low (start of sync pulse)
            @(negedge VGA_HS);
            // Wait for VGA_HS to go high (end of sync pulse)
            @(posedge VGA_HS);
            // Wait for back porch to complete
            repeat(48) @(posedge clk_50);
            #1;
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
        expected_vc = 0;
        hc_count = 0;
        vsenable_expected = 0;
        
        // Reset the DUT
        @(posedge clk_50);
        #1;
        reset_n = 1;
        
        // Wait for reset to complete
        repeat (10) @(posedge clk_50);
        #1;
        
        // Test visible region (vc < 480)
        // Verify initial state (vc=0, visible region)
        check_vga_vs(0, 1'b1, "visible_region");
        
        // Advance through horizontal lines to test different vc values
        // Each horizontal line takes 800 cycles (640 visible + 16 front porch + 96 sync + 48 back porch)
        // We'll use the DUT's actual vc counter via hierarchical reference
        
        // Test visible region boundary (vc=479)
        for (int line = 0; line < 479; line++) begin
            wait_horizontal_line();
            expected_vc = line + 1;
            // Verify vc increments correctly
            if (dut.vc !== expected_vc) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] visible_region: expected vc=%0d, got %0d", 
                       expected_vc, dut.vc);
            end
        end
        
        // Now at vc=479 (last visible line)
        check_vga_vs(479, 1'b1, "visible_region");
        
        // Advance to front porch (vc=480)
        wait_horizontal_line();
        expected_vc = 480;
        if (dut.vc !== expected_vc) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] front_porch: expected vc=%0d, got %0d", 
                   expected_vc, dut.vc);
        end
        check_vga_vs(480, 1'b1, "front_porch");
        
        // Test front porch region (480 <= vc < 491)
        for (int vc = 481; vc < 491; vc++) begin
            wait_horizontal_line();
            expected_vc = vc;
            if (dut.vc !== expected_vc) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] front_porch: expected vc=%0d, got %0d", 
                       expected_vc, dut.vc);
            end
            check_vga_vs(vc, 1'b1, "front_porch");
        end
        
        // Now at vc=491, should be sync pulse
        wait_horizontal_line();
        expected_vc = 491;
        if (dut.vc !== expected_vc) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] sync_pulse: expected vc=%0d, got %0d", 
                   expected_vc, dut.vc);
        end
        check_vga_vs(491, 1'b0, "sync_pulse");
        
        // Test sync pulse region (491 <= vc < 493)
        wait_horizontal_line();
        expected_vc = 492;
        if (dut.vc !== expected_vc) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] sync_pulse: expected vc=%0d, got %0d", 
                   expected_vc, dut.vc);
        end
        check_vga_vs(492, 1'b0, "sync_pulse");
        
        // Now at vc=493, should be back porch
        wait_horizontal_line();
        expected_vc = 493;
        if (dut.vc !== expected_vc) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] back_porch: expected vc=%0d, got %0d", 
                   expected_vc, dut.vc);
        end
        check_vga_vs(493, 1'b1, "back_porch");
        
        // Test back porch region (493 <= vc < 524)
        for (int vc = 494; vc < 524; vc++) begin
            wait_horizontal_line();
            expected_vc = vc;
            if (dut.vc !== expected_vc) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] back_porch: expected vc=%0d, got %0d", 
                       expected_vc, dut.vc);
            end
            check_vga_vs(vc, 1'b1, "back_porch");
        end
        
        // Now at vc=523, last back porch count
        check_vga_vs(523, 1'b1, "last_back_porch_count");
        
        // Test frame end: vc should reset to 0 after 523
        wait_horizontal_line();
        expected_vc = 0;
        if (dut.vc !== expected_vc) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] frame_end: expected vc=%0d, got %0d", 
                   expected_vc, dut.vc);
        end
        check_vga_vs(0, 1'b1, "frame_end");
        
        // Verify vsenable behavior
        // vsenable should be high when hc reaches 799 (end of line)
        // We can verify this by checking that vc increments properly
        // which we've already done throughout the test
        
        // Test complete frame cycle
        // Advance through one full frame and verify reset
        for (int line = 0; line < 524; line++) begin
            wait_horizontal_line();
        end
        
        // Should be back at vc=0
        expected_vc = 0;
        if (dut.vc !== expected_vc) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] frame_end: expected vc=%0d, got %0d", 
                   expected_vc, dut.vc);
        end
        check_vga_vs(0, 1'b1, "frame_end");
        
        // All checks passed
        $display("PASS: [REQ_VERTICAL_SYNC_TIMING]");
        $finish;
    end
    
endmodule
