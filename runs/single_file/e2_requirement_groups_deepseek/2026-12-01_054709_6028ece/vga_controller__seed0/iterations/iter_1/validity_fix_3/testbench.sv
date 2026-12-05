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

// Internal signals for monitoring
logic clk_25_monitor;
logic [10:0] hc_monitor;
logic [10:0] vc_monitor;
logic vsenable_monitor;
logic vidon_monitor;
logic [11:0] vid_data_monitor;

// Clock generation
initial clk_50 = 0;
always #10 clk_50 = ~clk_50; // 50 MHz clock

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

// Testbench variables
integer test_count = 0;

// Task to check a condition
task check_condition(input logic condition, input string message);
begin
    test_count++;
    if (!condition) begin
        $display("FAIL: %s", message);
        $fatal(1, "FAIL: %s", message);
    end
end
endtask

// Task to wait for a specific hc value and settle
task wait_for_hc(input logic [10:0] target_hc);
begin
    wait (hc_monitor == target_hc);
    @(posedge clk_25_monitor);
    #1; // Allow combinational logic to settle
end
endtask

// Task to wait for a specific vc value and settle
task wait_for_vc(input logic [10:0] target_vc);
begin
    wait (vc_monitor == target_vc);
    @(posedge clk_25_monitor);
    #1; // Allow combinational logic to settle
end
endtask

// Task to check reset behavior
task check_reset();
begin
    // Apply reset
    reset_n = 0;
    SW = 9'b0;
    pixel = 3'b0;
    read_data = 3'b0;
    @(posedge clk_50);
    @(negedge clk_50);
    #1;
    
    // [REQ_CLK_DIV_RESET] reset_active
    check_condition(clk_25_monitor == 0, "[REQ_CLK_DIV_RESET] clk_25 should be 0 during reset");
    
    // [REQ_HORIZONTAL_COUNTER_RESET] reset_active
    check_condition(hc_monitor == 0, "[REQ_HORIZONTAL_COUNTER_RESET] hc should be 0 during reset");
    check_condition(VGA_HS == 1, "[REQ_HORIZONTAL_COUNTER_RESET] VGA_HS should be deasserted (1) during reset");
    check_condition(vsenable_monitor == 0, "[REQ_HORIZONTAL_COUNTER_RESET] vsenable should be 0 during reset");
    
    // [REQ_VERTICAL_COUNTER_RESET] reset_active
    check_condition(vc_monitor == 0, "[REQ_VERTICAL_COUNTER_RESET] vc should be 0 during reset");
    check_condition(VGA_VS == 1, "[REQ_VERTICAL_COUNTER_RESET] VGA_VS should be deasserted (1) during reset");
    
    // [REQ_LED_STATUS_OUTPUT] reset_status
    check_condition(LEDR[9] == 0, "[REQ_LED_STATUS_OUTPUT] LEDR[9] should be 0 during reset");
    
    // Release reset
    reset_n = 1;
    @(posedge clk_50);
    @(negedge clk_50);
    #1;
end
endtask

// Task to check clock division
task check_clock_division();
begin
    logic prev_clk_25;
    integer i;
    
    // [REQ_CLK_DIV_RESET] clock_toggle
    // Verify clk_25 toggles on every rising edge of clk_50
    prev_clk_25 = clk_25_monitor;
    
    // Check that clk_25 toggles on every rising edge of clk_50
    for (i = 0; i < 20; i++) begin
        @(posedge clk_50);
        @(negedge clk_50);
        #1;
        // After each rising edge, clk_25 should have toggled
        check_condition(clk_25_monitor != prev_clk_25, 
            "[REQ_CLK_DIV_RESET] clk_25 should toggle on every rising edge of clk_50");
        prev_clk_25 = clk_25_monitor;
    end
    
    // Verify 50% duty cycle: clk_25 should be stable between rising edges
    for (i = 0; i < 10; i++) begin
        @(negedge clk_50);
        #1;
        prev_clk_25 = clk_25_monitor;
        @(negedge clk_50);
        #1;
        // clk_25 should have toggled once (on the rising edge between these falling edges)
        check_condition(clk_25_monitor != prev_clk_25, 
            "[REQ_CLK_DIV_RESET] clk_25 should toggle once per clk_50 period");
    end
end
endtask

// Task to check horizontal sync timing
task check_horizontal_sync();
begin
    // [REQ_HORIZONTAL_SYNC_TIMING] visible_region
    wait_for_hc(0);
    check_condition(VGA_HS == 1, "[REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high in visible region");
    
    wait_for_hc(100);
    check_condition(VGA_HS == 1, "[REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high in visible region");
    
    wait_for_hc(639);
    check_condition(VGA_HS == 1, "[REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high at end of visible region");
    
    // [REQ_HORIZONTAL_SYNC_TIMING] front_porch
    wait_for_hc(640);
    check_condition(VGA_HS == 1, "[REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high in front porch");
    
    wait_for_hc(655);
    check_condition(VGA_HS == 1, "[REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high at end of front porch");
    
    // [REQ_HORIZONTAL_SYNC_TIMING] sync_pulse
    wait_for_hc(656);
    check_condition(VGA_HS == 0, "[REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be low during sync pulse");
    
    wait_for_hc(700);
    check_condition(VGA_HS == 0, "[REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be low during sync pulse");
    
    wait_for_hc(751);
    check_condition(VGA_HS == 0, "[REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be low at end of sync pulse");
    
    // [REQ_HORIZONTAL_SYNC_TIMING] back_porch
    wait_for_hc(752);
    check_condition(VGA_HS == 1, "[REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high in back porch");
    
    wait_for_hc(799);
    check_condition(VGA_HS == 1, "[REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high at last back porch count");
    
    // [REQ_HORIZONTAL_SYNC_TIMING] line_end
    wait_for_hc(799);
    @(posedge clk_25_monitor);
    #1;
    check_condition(hc_monitor == 0, "[REQ_HORIZONTAL_SYNC_TIMING] hc should reset to 0 after 799");
    check_condition(vsenable_monitor == 1, "[REQ_HORIZONTAL_SYNC_TIMING] vsenable should be asserted at line end");
end
endtask

// Task to check vertical sync timing
task check_vertical_sync();
begin
    // Wait for vc to reach 0
    wait_for_vc(0);
    
    // [REQ_VERTICAL_SYNC_TIMING] visible_region
    check_condition(VGA_VS == 1, "[REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high in visible region");
    
    // Wait for vc to reach 100
    wait_for_vc(100);
    check_condition(VGA_VS == 1, "[REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high in visible region");
    
    // Wait for vc to reach 479
    wait_for_vc(479);
    check_condition(VGA_VS == 1, "[REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at end of visible region");
    
    // [REQ_VERTICAL_SYNC_TIMING] front_porch
    wait_for_vc(480);
    check_condition(VGA_VS == 1, "[REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high in front porch");
    
    wait_for_vc(490);
    check_condition(VGA_VS == 1, "[REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at end of front porch");
    
    // [REQ_VERTICAL_SYNC_TIMING] sync_pulse
    wait_for_vc(491);
    check_condition(VGA_VS == 0, "[REQ_VERTICAL_SYNC_TIMING] VGA_VS should be low during sync pulse");
    
    wait_for_vc(492);
    check_condition(VGA_VS == 0, "[REQ_VERTICAL_SYNC_TIMING] VGA_VS should be low during sync pulse");
    
    // [REQ_VERTICAL_SYNC_TIMING] back_porch
    wait_for_vc(493);
    check_condition(VGA_VS == 1, "[REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high in back porch");
    
    wait_for_vc(523);
    check_condition(VGA_VS == 1, "[REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at last back porch count");
    
    // [REQ_VERTICAL_SYNC_TIMING] frame_end
    wait_for_vc(523);
    // Wait for next line end
    wait_for_hc(799);
    @(posedge clk_25_monitor);
    #1;
    check_condition(vc_monitor == 0, "[REQ_VERTICAL_SYNC_TIMING] vc should reset to 0 after 523");
end
endtask

// Task to check pixel output blanking
task check_pixel_blanking();
begin
    // [REQ_PIXEL_OUTPUT_BLANKING] blanking_period
    // Check during horizontal blanking (hc >= 640)
    wait_for_hc(650);
    check_condition(VGA_R == 0, "[REQ_PIXEL_OUTPUT_BLANKING] VGA_R should be 0 during blanking");
    check_condition(VGA_G == 0, "[REQ_PIXEL_OUTPUT_BLANKING] VGA_G should be 0 during blanking");
    check_condition(VGA_B == 0, "[REQ_PIXEL_OUTPUT_BLANKING] VGA_B should be 0 during blanking");
    
    // Check during vertical blanking (vc >= 480)
    wait_for_vc(500);
    wait_for_hc(100);
    check_condition(VGA_R == 0, "[REQ_PIXEL_OUTPUT_BLANKING] VGA_R should be 0 during vertical blanking");
    check_condition(VGA_G == 0, "[REQ_PIXEL_OUTPUT_BLANKING] VGA_G should be 0 during vertical blanking");
    check_condition(VGA_B == 0, "[REQ_PIXEL_OUTPUT_BLANKING] VGA_B should be 0 during vertical blanking");
    
    // [REQ_PIXEL_OUTPUT_BLANKING] visible_outside_pattern
    // Check in visible region but outside test pattern (hc >= 480 && hc < 640)
    wait_for_vc(100);
    wait_for_hc(500);
    check_condition(VGA_R == 0, "[REQ_PIXEL_OUTPUT_BLANKING] VGA_R should be 0 outside test pattern");
    check_condition(VGA_G == 0, "[REQ_PIXEL_OUTPUT_BLANKING] VGA_G should be 0 outside test pattern");
    check_condition(VGA_B == 0, "[REQ_PIXEL_OUTPUT_BLANKING] VGA_B should be 0 outside test pattern");
end
endtask

// Task to check pixel output visible
task check_pixel_visible();
begin
    // [REQ_PIXEL_OUTPUT_VISIBLE] test_pattern_area
    // Check in test pattern area (hc < 480 && vc < 400)
    wait_for_vc(50);
    wait_for_hc(100);
    
    // vid_data should be 12'd10 in read_addr area (hc < 400)
    if (hc_monitor < 400) begin
        check_condition(VGA_R == 4'b0001, "[REQ_PIXEL_OUTPUT_VISIBLE] VGA_R should match vid_data[11:8]");
        check_condition(VGA_G == 4'b0000, "[REQ_PIXEL_OUTPUT_VISIBLE] VGA_G should match vid_data[7:4]");
        check_condition(VGA_B == 4'b1010, "[REQ_PIXEL_OUTPUT_VISIBLE] VGA_B should match vid_data[3:0]");
    end
    
    // Check in test pattern area but outside read_addr area (400 <= hc < 480)
    wait_for_hc(450);
    // vid_data should be 12'b101010101010
    check_condition(VGA_R == 4'b1010, "[REQ_PIXEL_OUTPUT_VISIBLE] VGA_R should match vid_data[11:8]");
    check_condition(VGA_G == 4'b1010, "[REQ_PIXEL_OUTPUT_VISIBLE] VGA_G should match vid_data[7:4]");
    check_condition(VGA_B == 4'b1010, "[REQ_PIXEL_OUTPUT_VISIBLE] VGA_B should match vid_data[3:0]");
end
endtask

// Task to check read address generation
task check_read_addr();
begin
    // [REQ_READ_ADDR_GENERATION] read_addr_active
    // Check in read address area (hc < 400 && vc < 480)
    wait_for_vc(50);
    wait_for_hc(100);
    
    // Expected read_addr = hc/10 + (vc/10)*48
    // For hc=100, vc=50: 10 + 5*48 = 250
    check_condition(read_addr == 250, "[REQ_READ_ADDR_GENERATION] read_addr should be hc/10 + (vc/10)*48");
    check_condition(vid_data_monitor == 12'd10, "[REQ_READ_ADDR_GENERATION] vid_data should be 12'd10 in read_addr area");
    
    // Check another position
    wait_for_hc(200);
    // For hc=200, vc=50: 20 + 5*48 = 260
    check_condition(read_addr == 260, "[REQ_READ_ADDR_GENERATION] read_addr should be hc/10 + (vc/10)*48");
    
    // [REQ_READ_ADDR_GENERATION] read_addr_inactive
    // Check outside read_addr area (hc >= 400)
    wait_for_hc(450);
    check_condition(read_addr == 0, "[REQ_READ_ADDR_GENERATION] read_addr should be 0 outside read_addr area");
    check_condition(vid_data_monitor == 12'b101010101010, "[REQ_READ_ADDR_GENERATION] vid_data should be 12'b101010101010 outside read_addr area");
    
    // Check in vertical blanking (vc >= 480)
    wait_for_vc(500);
    wait_for_hc(100);
    check_condition(read_addr == 0, "[REQ_READ_ADDR_GENERATION] read_addr should be 0 in vertical blanking");
end
endtask

// Task to check visible region detection
task check_visible_region();
begin
    // [REQ_VISIBLE_REGION_DETECTION] visible_region
    wait_for_vc(100);
    wait_for_hc(100);
    check_condition(vidon_monitor == 1, "[REQ_VISIBLE_REGION_DETECTION] vidon should be high in visible region");
    
    // [REQ_VISIBLE_REGION_DETECTION] non_visible_region
    // Check horizontal non-visible
    wait_for_hc(650);
    check_condition(vidon_monitor == 0, "[REQ_VISIBLE_REGION_DETECTION] vidon should be low in horizontal non-visible region");
    
    // Check vertical non-visible
    wait_for_vc(500);
    wait_for_hc(100);
    check_condition(vidon_monitor == 0, "[REQ_VISIBLE_REGION_DETECTION] vidon should be low in vertical non-visible region");
end
endtask

// Task to check LED status output
task check_led_status();
begin
    // [REQ_LED_STATUS_OUTPUT] switch_status
    SW = 9'b101010101;
    @(negedge clk_50);
    #1;
    check_condition(LEDR[8:0] == SW, "[REQ_LED_STATUS_OUTPUT] LEDR[8:0] should mirror SW");
    
    SW = 9'b010101010;
    @(negedge clk_50);
    #1;
    check_condition(LEDR[8:0] == SW, "[REQ_LED_STATUS_OUTPUT] LEDR[8:0] should mirror SW");
    
    // [REQ_LED_STATUS_OUTPUT] reset_status
    reset_n = 0;
    @(negedge clk_50);
    #1;
    check_condition(LEDR[9] == 0, "[REQ_LED_STATUS_OUTPUT] LEDR[9] should be 0 during reset");
    
    reset_n = 1;
    @(negedge clk_50);
    #1;
    check_condition(LEDR[9] == 1, "[REQ_LED_STATUS_OUTPUT] LEDR[9] should be 1 after reset");
end
endtask

// Main test sequence
initial begin
    // Initialize inputs
    reset_n = 1;
    SW = 9'b0;
    pixel = 3'b0;
    read_data = 3'b0;
    
    // Wait for initial stabilization
    #100;
    
    // Run tests
    check_reset();
    check_clock_division();
    check_horizontal_sync();
    check_vertical_sync();
    check_pixel_blanking();
    check_pixel_visible();
    check_read_addr();
    check_visible_region();
    check_led_status();
    
    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #1000000;
    $display("TIMEOUT: Testbench exceeded time limit");
    $fatal(1, "TIMEOUT: Testbench exceeded time limit");
end

endmodule
