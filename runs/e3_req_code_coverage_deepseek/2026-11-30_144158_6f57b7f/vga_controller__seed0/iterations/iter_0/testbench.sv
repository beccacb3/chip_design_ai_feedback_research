`timescale 1ns/1ps

module tb_vga_controller;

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

// Internal monitoring signals
logic clk_25_monitor;
logic [10:0] hc_monitor;
logic [9:0] vc_monitor;
logic vsenable_monitor;
logic vidon_monitor;
logic [11:0] vid_data_monitor;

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

// Monitor internal signals (assuming they are accessible via hierarchical reference)
// Note: This is for verification purposes only; actual DUT may not expose these
// We'll use hierarchical references if available, otherwise we'll infer from outputs
// For this testbench, we'll use hierarchical references assuming they exist
assign clk_25_monitor = dut.clk_25;
assign hc_monitor = dut.hc;
assign vc_monitor = dut.vc;
assign vsenable_monitor = dut.vsenable;
assign vidon_monitor = dut.vidon;
assign vid_data_monitor = dut.vid_data;

// Testbench control
initial begin
    // Initialize inputs
    reset_n = 0;
    SW = 9'b0;
    pixel = 3'b0;
    read_data = 3'b0;
    
    // Apply reset
    #20;
    check_reset_values();
    
    // Release reset
    reset_n = 1;
    #20;
    
    // Test clock division
    check_clock_division();
    
    // Test horizontal counter and sync timing
    check_horizontal_timing();
    
    // Test vertical counter and sync timing
    check_vertical_timing();
    
    // Test pixel output blanking
    check_pixel_blanking();
    
    // Test pixel output visible
    check_pixel_visible();
    
    // Test read address generation
    check_read_addr();
    
    // Test visible region detection
    check_visible_region();
    
    // Test LED status output
    check_led_status();
    
    $display("ALL TESTS PASSED");
    $finish;
end

// Task: Check reset values
task check_reset_values();
    begin
        // [REQ_CLK_DIV_RESET] reset_active
        if (dut.clk_25 !== 0)
            $fatal(1, "[REQ_CLK_DIV_RESET] FAIL: clk_25 not cleared on reset");
        
        // [REQ_HORIZONTAL_COUNTER_RESET] reset_active
        if (dut.hc !== 0)
            $fatal(1, "[REQ_HORIZONTAL_COUNTER_RESET] FAIL: hc not cleared on reset");
        if (dut.VGA_HS !== 1)
            $fatal(1, "[REQ_HORIZONTAL_COUNTER_RESET] FAIL: VGA_HS not deasserted on reset");
        if (dut.vsenable !== 0)
            $fatal(1, "[REQ_HORIZONTAL_COUNTER_RESET] FAIL: vsenable not cleared on reset");
        
        // [REQ_VERTICAL_COUNTER_RESET] reset_active
        if (dut.vc !== 0)
            $fatal(1, "[REQ_VERTICAL_COUNTER_RESET] FAIL: vc not cleared on reset");
        if (dut.VGA_VS !== 1)
            $fatal(1, "[REQ_VERTICAL_COUNTER_RESET] FAIL: VGA_VS not deasserted on reset");
        
        // [REQ_LED_STATUS_OUTPUT] reset_status
        if (LEDR[9] !== 0)
            $fatal(1, "[REQ_LED_STATUS_OUTPUT] FAIL: LEDR[9] not reflecting reset_n");
        if (LEDR[8:0] !== SW)
            $fatal(1, "[REQ_LED_STATUS_OUTPUT] FAIL: LEDR[8:0] not reflecting SW");
    end
endtask

// Task: Check clock division
task check_clock_division();
    integer i;
    logic prev_clk_25;
    begin
        // [REQ_CLK_DIV_RESET] clock_toggle
        // Wait for a few clock cycles and check clk_25 toggles
        prev_clk_25 = dut.clk_25;
        #5; // Sample at non-edge
        for (i = 0; i < 10; i++) begin
            @(posedge clk_50);
            #1; // Small delay to avoid race
            if (dut.clk_25 === prev_clk_25)
                $fatal(1, "[REQ_CLK_DIV_RESET] FAIL: clk_25 not toggling");
            prev_clk_25 = dut.clk_25;
        end
    end
endtask

// Task: Check horizontal timing
task check_horizontal_timing();
    integer i;
    logic [10:0] expected_hc;
    logic expected_hs;
    logic expected_vsenable;
    begin
        // Wait for a full horizontal line
        expected_hc = 0;
        for (i = 0; i < 800; i++) begin
            @(posedge clk_50);
            #1; // Sample after edge
            
            // Check hc value
            if (dut.hc !== expected_hc)
                $fatal(1, "[REQ_HORIZONTAL_SYNC_TIMING] FAIL: hc mismatch at cycle %0d, expected %0d, got %0d", i, expected_hc, dut.hc);
            
            // Check VGA_HS based on hc
            if (expected_hc < 640) begin
                // [REQ_HORIZONTAL_SYNC_TIMING] visible_region
                expected_hs = 1;
            end else if (expected_hc < 656) begin
                // [REQ_HORIZONTAL_SYNC_TIMING] front_porch
                expected_hs = 1;
            end else if (expected_hc < 752) begin
                // [REQ_HORIZONTAL_SYNC_TIMING] sync_pulse
                expected_hs = 0;
            end else begin
                // [REQ_HORIZONTAL_SYNC_TIMING] back_porch
                expected_hs = 1;
            end
            
            if (dut.VGA_HS !== expected_hs)
                $fatal(1, "[REQ_HORIZONTAL_SYNC_TIMING] FAIL: VGA_HS mismatch at hc=%0d, expected %0d, got %0d", expected_hc, expected_hs, dut.VGA_HS);
            
            // Check vsenable at line end
            if (expected_hc == 799) begin
                // [REQ_HORIZONTAL_SYNC_TIMING] line_end
                expected_vsenable = 1;
            end else begin
                expected_vsenable = 0;
            end
            
            if (dut.vsenable !== expected_vsenable)
                $fatal(1, "[REQ_HORIZONTAL_SYNC_TIMING] FAIL: vsenable mismatch at hc=%0d, expected %0d, got %0d", expected_hc, expected_vsenable, dut.vsenable);
            
            // Increment expected hc
            if (expected_hc == 799)
                expected_hc = 0;
            else
                expected_hc = expected_hc + 1;
        end
        
        // [REQ_HORIZONTAL_SYNC_TIMING] last_back_porch_count
        // Check that hc resets to 0 after 799
        @(posedge clk_50);
        #1;
        if (dut.hc !== 0)
            $fatal(1, "[REQ_HORIZONTAL_SYNC_TIMING] FAIL: hc not reset to 0 after 799");
    end
endtask

// Task: Check vertical timing
task check_vertical_timing();
    integer i, j;
    logic [9:0] expected_vc;
    logic expected_vs;
    begin
        // Wait for a full frame (524 lines)
        expected_vc = 0;
        for (i = 0; i < 524; i++) begin
            // Wait for vsenable to increment vc
            for (j = 0; j < 800; j++) begin
                @(posedge clk_50);
                #1;
            end
            
            // Check vc value
            if (dut.vc !== expected_vc)
                $fatal(1, "[REQ_VERTICAL_SYNC_TIMING] FAIL: vc mismatch at line %0d, expected %0d, got %0d", i, expected_vc, dut.vc);
            
            // Check VGA_VS based on vc
            if (expected_vc < 480) begin
                // [REQ_VERTICAL_SYNC_TIMING] visible_region
                expected_vs = 1;
            end else if (expected_vc < 491) begin
                // [REQ_VERTICAL_SYNC_TIMING] front_porch
                expected_vs = 1;
            end else if (expected_vc < 493) begin
                // [REQ_VERTICAL_SYNC_TIMING] sync_pulse
                expected_vs = 0;
            end else begin
                // [REQ_VERTICAL_SYNC_TIMING] back_porch
                expected_vs = 1;
            end
            
            if (dut.VGA_VS !== expected_vs)
                $fatal(1, "[REQ_VERTICAL_SYNC_TIMING] FAIL: VGA_VS mismatch at vc=%0d, expected %0d, got %0d", expected_vc, expected_vs, dut.VGA_VS);
            
            // Increment expected vc
            if (expected_vc == 523)
                expected_vc = 0;
            else
                expected_vc = expected_vc + 1;
        end
        
        // [REQ_VERTICAL_SYNC_TIMING] frame_end
        // Check that vc resets to 0 after 523
        @(posedge clk_50);
        #1;
        if (dut.vc !== 0)
            $fatal(1, "[REQ_VERTICAL_SYNC_TIMING] FAIL: vc not reset to 0 after 523");
        
        // [REQ_VERTICAL_SYNC_TIMING] last_back_porch_count
        // Check vc=523 is last back porch count
        // Already verified in loop
    end
endtask

// Task: Check pixel blanking
task check_pixel_blanking();
    integer i, j;
    begin
        // Check blanking during horizontal blanking (hc >= 640)
        for (i = 0; i < 10; i++) begin
            // Wait until hc >= 640
            while (dut.hc < 640) @(posedge clk_50);
            #1;
            // [REQ_PIXEL_OUTPUT_BLANKING] blanking_period
            if (VGA_R !== 0 || VGA_G !== 0 || VGA_B !== 0)
                $fatal(1, "[REQ_PIXEL_OUTPUT_BLANKING] FAIL: RGB not zero during horizontal blanking");
            @(posedge clk_50);
        end
        
        // Check blanking during vertical blanking (vc >= 480)
        // Wait for vc >= 480
        while (dut.vc < 480) @(posedge clk_50);
        #1;
        // [REQ_PIXEL_OUTPUT_BLANKING] blanking_period
        if (VGA_R !== 0 || VGA_G !== 0 || VGA_B !== 0)
            $fatal(1, "[REQ_PIXEL_OUTPUT_BLANKING] FAIL: RGB not zero during vertical blanking");
        
        // [REQ_PIXEL_OUTPUT_BLANKING] visible_outside_pattern
        // Check visible region but outside test pattern (hc >= 480 && hc < 640)
        // Wait for hc in [480, 640) and vc < 480
        while (!(dut.hc >= 480 && dut.hc < 640 && dut.vc < 480)) @(posedge clk_50);
        #1;
        // In this region, vidon=1 but vid_data is 12'b101010101010
        // So RGB should be 4'b1010 each
        if (VGA_R !== 4'b1010 || VGA_G !== 4'b1010 || VGA_B !== 4'b1010)
            $fatal(1, "[REQ_PIXEL_OUTPUT_BLANKING] FAIL: RGB not correct in visible outside pattern");
    end
endtask

// Task: Check pixel visible
task check_pixel_visible();
    integer i, j;
    begin
        // Check test pattern area (hc < 480 && vc < 400)
        // Wait for hc < 480 and vc < 400
        while (!(dut.hc < 480 && dut.vc < 400)) @(posedge clk_50);
        #1;
        // [REQ_PIXEL_OUTPUT_VISIBLE] test_pattern_area
        // vid_data should be 12'd10 = 12'b000000001010
        // So RGB should be R=0000, G=0000, B=1010
        if (VGA_R !== 4'b0000 || VGA_G !== 4'b0000 || VGA_B !== 4'b1010)
            $fatal(1, "[REQ_PIXEL_OUTPUT_VISIBLE] FAIL: RGB not correct in test pattern area");
    end
endtask

// Task: Check read address generation
task check_read_addr();
    integer i, j;
    logic [10:0] expected_addr;
    logic [11:0] expected_vid_data;
    begin
        // Check read_addr active area (hc < 400 && vc < 480)
        // Wait for hc < 400 and vc < 480
        while (!(dut.hc < 400 && dut.vc < 480)) @(posedge clk_50);
        #1;
        // [REQ_READ_ADDR_GENERATION] read_addr_active
        expected_addr = dut.hc/10 + (dut.vc/10)*48;
        if (dut.read_addr !== expected_addr)
            $fatal(1, "[REQ_READ_ADDR_GENERATION] FAIL: read_addr mismatch, expected %0d, got %0d", expected_addr, dut.read_addr);
        if (dut.vid_data !== 12'd10)
            $fatal(1, "[REQ_READ_ADDR_GENERATION] FAIL: vid_data not 12'd10 in active area");
        
        // Check read_addr inactive area (hc >= 400 || vc >= 480)
        // Wait for hc >= 400 or vc >= 480
        while (!(dut.hc >= 400 || dut.vc >= 480)) @(posedge clk_50);
        #1;
        // [REQ_READ_ADDR_GENERATION] read_addr_inactive
        if (dut.read_addr !== 0)
            $fatal(1, "[REQ_READ_ADDR_GENERATION] FAIL: read_addr not 0 in inactive area");
        if (dut.vid_data !== 12'b101010101010)
            $fatal(1, "[REQ_READ_ADDR_GENERATION] FAIL: vid_data not 12'b101010101010 in inactive area");
    end
endtask

// Task: Check visible region detection
task check_visible_region();
    integer i;
    begin
        // Check visible region (hc < 640 && vc < 480)
        // Wait for hc < 640 and vc < 480
        while (!(dut.hc < 640 && dut.vc < 480)) @(posedge clk_50);
        #1;
        // [REQ_VISIBLE_REGION_DETECTION] visible_region
        if (dut.vidon !== 1)
            $fatal(1, "[REQ_VISIBLE_REGION_DETECTION] FAIL: vidon not asserted in visible region");
        
        // Check non-visible region (hc >= 640 || vc >= 480)
        // Wait for hc >= 640 or vc >= 480
        while (!(dut.hc >= 640 || dut.vc >= 480)) @(posedge clk_50);
        #1;
        // [REQ_VISIBLE_REGION_DETECTION] non_visible_region
        if (dut.vidon !== 0)
            $fatal(1, "[REQ_VISIBLE_REGION_DETECTION] FAIL: vidon not deasserted in non-visible region");
    end
endtask

// Task: Check LED status
task check_led_status();
    begin
        // [REQ_LED_STATUS_OUTPUT] switch_status
        SW = 9'b101010101;
        #10;
        if (LEDR[8:0] !== SW)
            $fatal(1, "[REQ_LED_STATUS_OUTPUT] FAIL: LEDR[8:0] not reflecting SW");
        
        // [REQ_LED_STATUS_OUTPUT] reset_status
        reset_n = 0;
        #10;
        if (LEDR[9] !== 0)
            $fatal(1, "[REQ_LED_STATUS_OUTPUT] FAIL: LEDR[9] not reflecting reset_n");
        reset_n = 1;
        #10;
        if (LEDR[9] !== 1)
            $fatal(1, "[REQ_LED_STATUS_OUTPUT] FAIL: LEDR[9] not reflecting reset_n");
    end
endtask

endmodule
