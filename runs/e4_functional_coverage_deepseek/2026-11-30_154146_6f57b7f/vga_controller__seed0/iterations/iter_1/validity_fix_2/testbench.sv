`timescale 1ns/1ps

module tb_vga_controller;

// DUT signals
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

// Monitor internal signals (hierarchical reference)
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
    
    // Test horizontal timing
    check_horizontal_timing();
    
    // Test vertical timing
    check_vertical_timing();
    
    // Test pixel output
    check_pixel_output();
    
    // Test read address generation
    check_read_addr();
    
    // Test visible region detection
    check_visible_region();
    
    // Test LED output
    check_led_output();
    
    $display("ALL TESTS PASSED");
    $finish;
end

// Task: Check reset values
task check_reset_values();
    begin
        // [REQ_CLK_DIV_RESET] reset_active
        if (clk_25_monitor !== 0)
            $fatal(1, "FAIL [REQ_CLK_DIV_RESET]: clk_25 not cleared on reset");
        
        // [REQ_HORIZONTAL_COUNTER_RESET] reset_active
        if (hc_monitor !== 0)
            $fatal(1, "FAIL [REQ_HORIZONTAL_COUNTER_RESET]: hc not cleared on reset");
        if (VGA_HS !== 1)
            $fatal(1, "FAIL [REQ_HORIZONTAL_COUNTER_RESET]: VGA_HS not deasserted on reset");
        if (vsenable_monitor !== 0)
            $fatal(1, "FAIL [REQ_HORIZONTAL_COUNTER_RESET]: vsenable not cleared on reset");
        
        // [REQ_VERTICAL_COUNTER_RESET] reset_active
        if (vc_monitor !== 0)
            $fatal(1, "FAIL [REQ_VERTICAL_COUNTER_RESET]: vc not cleared on reset");
        if (VGA_VS !== 1)
            $fatal(1, "FAIL [REQ_VERTICAL_COUNTER_RESET]: VGA_VS not deasserted on reset");
        
        // [REQ_LED_STATUS_OUTPUT] reset_status
        if (LEDR[9] !== 0)
            $fatal(1, "FAIL [REQ_LED_STATUS_OUTPUT]: LEDR[9] not reflecting reset_n");
    end
endtask

// Task: Check clock division
task check_clock_division();
    integer i;
    logic prev_clk_25;
    begin
        // [REQ_CLK_DIV_RESET] clock_toggle
        prev_clk_25 = clk_25_monitor;
        for (i = 0; i < 10; i++) begin
            @(posedge clk_50);
            #5; // Wait for DUT to settle
            if (clk_25_monitor !== ~prev_clk_25)
                $fatal(1, "FAIL [REQ_CLK_DIV_RESET]: clk_25 not toggling correctly");
            prev_clk_25 = clk_25_monitor;
        end
    end
endtask

// Task: Check horizontal timing
task check_horizontal_timing();
    integer i;
    logic [10:0] expected_hc;
    begin
        // Synchronize to a known state: wait for hc to wrap to 0
        // First, wait for hc to reach 799, then wait for it to become 0
        wait (hc_monitor == 799);
        @(posedge clk_50); // Sample on clk_50 edge
        #5; // Wait for DUT to settle
        if (hc_monitor !== 0)
            $fatal(1, "FAIL [REQ_HORIZONTAL_SYNC_TIMING]: hc not reset at line end");
        if (vsenable_monitor !== 1)
            $fatal(1, "FAIL [REQ_HORIZONTAL_SYNC_TIMING]: vsenable not asserted at line end");
        
        // Now hc is at 0, check the full horizontal cycle
        // [REQ_HORIZONTAL_SYNC_TIMING] visible_region
        expected_hc = 0;
        for (i = 0; i < 640; i++) begin
            @(posedge clk_50);
            #5; // Wait for DUT to settle
            if (hc_monitor !== expected_hc)
                $fatal(1, "FAIL [REQ_HORIZONTAL_SYNC_TIMING]: hc mismatch in visible region");
            if (VGA_HS !== 1)
                $fatal(1, "FAIL [REQ_HORIZONTAL_SYNC_TIMING]: VGA_HS not high in visible region");
            expected_hc = expected_hc + 1;
        end
        
        // [REQ_HORIZONTAL_SYNC_TIMING] front_porch
        for (i = 640; i < 656; i++) begin
            @(posedge clk_50);
            #5; // Wait for DUT to settle
            if (hc_monitor !== expected_hc)
                $fatal(1, "FAIL [REQ_HORIZONTAL_SYNC_TIMING]: hc mismatch in front porch");
            if (VGA_HS !== 1)
                $fatal(1, "FAIL [REQ_HORIZONTAL_SYNC_TIMING]: VGA_HS not high in front porch");
            expected_hc = expected_hc + 1;
        end
        
        // [REQ_HORIZONTAL_SYNC_TIMING] sync_pulse
        for (i = 656; i < 752; i++) begin
            @(posedge clk_50);
            #5; // Wait for DUT to settle
            if (hc_monitor !== expected_hc)
                $fatal(1, "FAIL [REQ_HORIZONTAL_SYNC_TIMING]: hc mismatch in sync pulse");
            if (VGA_HS !== 0)
                $fatal(1, "FAIL [REQ_HORIZONTAL_SYNC_TIMING]: VGA_HS not low in sync pulse");
            expected_hc = expected_hc + 1;
        end
        
        // [REQ_HORIZONTAL_SYNC_TIMING] back_porch
        for (i = 752; i < 800; i++) begin
            @(posedge clk_50);
            #5; // Wait for DUT to settle
            if (hc_monitor !== expected_hc)
                $fatal(1, "FAIL [REQ_HORIZONTAL_SYNC_TIMING]: hc mismatch in back porch");
            if (VGA_HS !== 1)
                $fatal(1, "FAIL [REQ_HORIZONTAL_SYNC_TIMING]: VGA_HS not high in back porch");
            expected_hc = expected_hc + 1;
        end
        
        // [REQ_HORIZONTAL_SYNC_TIMING] line_end
        @(posedge clk_50);
        #5; // Wait for DUT to settle
        if (hc_monitor !== 0)
            $fatal(1, "FAIL [REQ_HORIZONTAL_SYNC_TIMING]: hc not reset at line end");
        if (vsenable_monitor !== 1)
            $fatal(1, "FAIL [REQ_HORIZONTAL_SYNC_TIMING]: vsenable not asserted at line end");
        
        // [REQ_HORIZONTAL_SYNC_TIMING] last_back_porch_count
        // Check that hc reaches 799 before reset
        expected_hc = 0;
        for (i = 0; i < 799; i++) begin
            @(posedge clk_50);
            #5; // Wait for DUT to settle
            expected_hc = expected_hc + 1;
        end
        if (hc_monitor !== 799)
            $fatal(1, "FAIL [REQ_HORIZONTAL_SYNC_TIMING]: hc not reaching 799");
    end
endtask

// Task: Check vertical timing
task check_vertical_timing();
    integer i;
    logic [9:0] expected_vc;
    begin
        // Synchronize to a known state: wait for vc to wrap to 0
        // First, wait for vc to reach 523, then wait for it to become 0
        wait (vc_monitor == 523);
        wait (vsenable_monitor == 1);
        @(posedge clk_50);
        #5; // Wait for DUT to settle
        if (vc_monitor !== 0)
            $fatal(1, "FAIL [REQ_VERTICAL_SYNC_TIMING]: vc not reset at frame end");
        
        // Now vc is at 0, check the full vertical cycle
        // [REQ_VERTICAL_SYNC_TIMING] visible_region
        expected_vc = 0;
        for (i = 0; i < 480; i++) begin
            // Wait for vsenable to increment vc
            wait (vsenable_monitor == 1);
            @(posedge clk_50);
            #5; // Wait for DUT to settle
            if (vc_monitor !== expected_vc)
                $fatal(1, "FAIL [REQ_VERTICAL_SYNC_TIMING]: vc mismatch in visible region");
            if (VGA_VS !== 1)
                $fatal(1, "FAIL [REQ_VERTICAL_SYNC_TIMING]: VGA_VS not high in visible region");
            expected_vc = expected_vc + 1;
        end
        
        // [REQ_VERTICAL_SYNC_TIMING] front_porch
        for (i = 480; i < 491; i++) begin
            wait (vsenable_monitor == 1);
            @(posedge clk_50);
            #5; // Wait for DUT to settle
            if (vc_monitor !== expected_vc)
                $fatal(1, "FAIL [REQ_VERTICAL_SYNC_TIMING]: vc mismatch in front porch");
            if (VGA_VS !== 1)
                $fatal(1, "FAIL [REQ_VERTICAL_SYNC_TIMING]: VGA_VS not high in front porch");
            expected_vc = expected_vc + 1;
        end
        
        // [REQ_VERTICAL_SYNC_TIMING] sync_pulse
        for (i = 491; i < 493; i++) begin
            wait (vsenable_monitor == 1);
            @(posedge clk_50);
            #5; // Wait for DUT to settle
            if (vc_monitor !== expected_vc)
                $fatal(1, "FAIL [REQ_VERTICAL_SYNC_TIMING]: vc mismatch in sync pulse");
            if (VGA_VS !== 0)
                $fatal(1, "FAIL [REQ_VERTICAL_SYNC_TIMING]: VGA_VS not low in sync pulse");
            expected_vc = expected_vc + 1;
        end
        
        // [REQ_VERTICAL_SYNC_TIMING] back_porch
        for (i = 493; i < 524; i++) begin
            wait (vsenable_monitor == 1);
            @(posedge clk_50);
            #5; // Wait for DUT to settle
            if (vc_monitor !== expected_vc)
                $fatal(1, "FAIL [REQ_VERTICAL_SYNC_TIMING]: vc mismatch in back porch");
            if (VGA_VS !== 1)
                $fatal(1, "FAIL [REQ_VERTICAL_SYNC_TIMING]: VGA_VS not high in back porch");
            expected_vc = expected_vc + 1;
        end
        
        // [REQ_VERTICAL_SYNC_TIMING] frame_end
        wait (vsenable_monitor == 1);
        @(posedge clk_50);
        #5; // Wait for DUT to settle
        if (vc_monitor !== 0)
            $fatal(1, "FAIL [REQ_VERTICAL_SYNC_TIMING]: vc not reset at frame end");
        
        // [REQ_VERTICAL_SYNC_TIMING] last_back_porch_count
        // Check vc reaches 523
        expected_vc = 0;
        for (i = 0; i < 523; i++) begin
            wait (vsenable_monitor == 1);
            @(posedge clk_50);
            #5; // Wait for DUT to settle
            expected_vc = expected_vc + 1;
        end
        if (vc_monitor !== 523)
            $fatal(1, "FAIL [REQ_VERTICAL_SYNC_TIMING]: vc not reaching 523");
    end
endtask

// Task: Check pixel output
task check_pixel_output();
    begin
        // [REQ_PIXEL_OUTPUT_BLANKING] blanking_period
        // Check during horizontal blanking (hc >= 640)
        wait (hc_monitor == 640);
        @(posedge clk_50);
        #5; // Wait for DUT to settle
        if (VGA_R !== 0 || VGA_G !== 0 || VGA_B !== 0)
            $fatal(1, "FAIL [REQ_PIXEL_OUTPUT_BLANKING]: RGB not zero during blanking");
        
        // [REQ_PIXEL_OUTPUT_BLANKING] visible_outside_pattern
        // Check during visible region but outside test pattern (hc >= 480)
        wait (hc_monitor == 480 && vc_monitor < 400);
        @(posedge clk_50);
        #5; // Wait for DUT to settle
        if (VGA_R !== 0 || VGA_G !== 0 || VGA_B !== 0)
            $fatal(1, "FAIL [REQ_PIXEL_OUTPUT_BLANKING]: RGB not zero outside pattern");
        
        // [REQ_PIXEL_OUTPUT_VISIBLE] test_pattern_area
        // Check during test pattern area (hc < 480 && vc < 400)
        wait (hc_monitor == 100 && vc_monitor == 100);
        @(posedge clk_50);
        #5; // Wait for DUT to settle
        if (VGA_R !== vid_data_monitor[11:8] || 
            VGA_G !== vid_data_monitor[7:4] || 
            VGA_B !== vid_data_monitor[3:0])
            $fatal(1, "FAIL [REQ_PIXEL_OUTPUT_VISIBLE]: RGB not matching vid_data in pattern area");
    end
endtask

// Task: Check read address generation
task check_read_addr();
    logic [10:0] expected_addr;
    begin
        // [REQ_READ_ADDR_GENERATION] read_addr_active
        // Check in active area (hc < 400 && vc < 480)
        wait (hc_monitor == 100 && vc_monitor == 100);
        @(posedge clk_50);
        #5; // Wait for DUT to settle
        expected_addr = 100/10 + (100/10)*48;
        if (read_addr !== expected_addr)
            $fatal(1, "FAIL [REQ_READ_ADDR_GENERATION]: read_addr mismatch in active area");
        if (vid_data_monitor !== 12'd10)
            $fatal(1, "FAIL [REQ_READ_ADDR_GENERATION]: vid_data not 10 in active area");
        
        // [REQ_READ_ADDR_GENERATION] read_addr_inactive
        // Check in inactive area (hc >= 400)
        wait (hc_monitor == 500 && vc_monitor == 100);
        @(posedge clk_50);
        #5; // Wait for DUT to settle
        if (read_addr !== 0)
            $fatal(1, "FAIL [REQ_READ_ADDR_GENERATION]: read_addr not 0 in inactive area");
        if (vid_data_monitor !== 12'b101010101010)
            $fatal(1, "FAIL [REQ_READ_ADDR_GENERATION]: vid_data not 0xAAA in inactive area");
    end
endtask

// Task: Check visible region detection
task check_visible_region();
    begin
        // [REQ_VISIBLE_REGION_DETECTION] visible_region
        wait (hc_monitor == 100 && vc_monitor == 100);
        @(posedge clk_50);
        #5; // Wait for DUT to settle
        if (vidon_monitor !== 1)
            $fatal(1, "FAIL [REQ_VISIBLE_REGION_DETECTION]: vidon not asserted in visible region");
        
        // [REQ_VISIBLE_REGION_DETECTION] non_visible_region
        wait (hc_monitor == 700 && vc_monitor == 100);
        @(posedge clk_50);
        #5; // Wait for DUT to settle
        if (vidon_monitor !== 0)
            $fatal(1, "FAIL [REQ_VISIBLE_REGION_DETECTION]: vidon not deasserted in non-visible region");
    end
endtask

// Task: Check LED output
task check_led_output();
    begin
        // [REQ_LED_STATUS_OUTPUT] switch_status
        SW = 9'b101010101;
        #10;
        if (LEDR[8:0] !== SW)
            $fatal(1, "FAIL [REQ_LED_STATUS_OUTPUT]: LEDR[8:0] not mirroring SW");
        
        // [REQ_LED_STATUS_OUTPUT] reset_status
        reset_n = 0;
        #10;
        if (LEDR[9] !== 0)
            $fatal(1, "FAIL [REQ_LED_STATUS_OUTPUT]: LEDR[9] not reflecting reset_n low");
        reset_n = 1;
        #10;
        if (LEDR[9] !== 1)
            $fatal(1, "FAIL [REQ_LED_STATUS_OUTPUT]: LEDR[9] not reflecting reset_n high");
    end
endtask

endmodule
