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
logic [10:0] vc_monitor;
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

// Monitor internal signals (assuming hierarchical access)
assign clk_25_monitor = dut.clk_25;
assign hc_monitor = dut.hc;
assign vc_monitor = dut.vc;
assign vsenable_monitor = dut.vsenable;
assign vidon_monitor = dut.vidon;
assign vid_data_monitor = dut.vid_data;

// Testbench variables
integer test_count = 0;

// Task to check a condition
task check(input logic condition, input string message);
begin
    test_count++;
    if (!condition) begin
        $display("FAIL: %s", message);
        $fatal(1, "FAIL: %s", message);
    end
end
endtask

// Task to wait for rising edge of clk_50 and sample after DUT settles
task wait_clk_50();
begin
    @(posedge clk_50);
    #5; // Wait for DUT combinational/sequential logic to settle
end
endtask

// Task to wait for rising edge of clk_25 and sample after DUT settles
task wait_clk_25();
begin
    @(posedge clk_25_monitor);
    #5;
end
endtask

// Task to apply reset
task apply_reset();
begin
    reset_n = 0;
    SW = 9'b0;
    pixel = 3'b0;
    read_data = 3'b0;
    repeat(5) wait_clk_50();
    // Release reset on falling edge to avoid race with rising edge
    @(negedge clk_50);
    reset_n = 1;
    #5; // Settle after reset release
end
endtask

// Test 1: Reset behavior [REQ_CLK_DIV_RESET]
task test_reset_clk_div();
begin
    $display("Testing reset clock division [REQ_CLK_DIV_RESET]");
    reset_n = 0;
    SW = 9'b0;
    pixel = 3'b0;
    read_data = 3'b0;
    wait_clk_50();
    check(clk_25_monitor == 0, "[REQ_CLK_DIV_RESET] clk_25 should be 0 during reset");
    
    // Release reset on falling edge
    @(negedge clk_50);
    reset_n = 1;
    #5; // Settle after reset release
    
    // Wait for first rising edge after reset release
    @(posedge clk_50);
    #5; // Sample after DUT updates
    check(clk_25_monitor == 1, "[REQ_CLK_DIV_RESET] clk_25 should toggle to 1 after reset");
    
    // Wait for next rising edge
    @(posedge clk_50);
    #5;
    check(clk_25_monitor == 0, "[REQ_CLK_DIV_RESET] clk_25 should toggle back to 0");
    
    // Wait for next rising edge
    @(posedge clk_50);
    #5;
    check(clk_25_monitor == 1, "[REQ_CLK_DIV_RESET] clk_25 should toggle to 1 again");
end
endtask

// Test 2: Horizontal counter reset [REQ_HORIZONTAL_COUNTER_RESET]
task test_horizontal_reset();
begin
    $display("Testing horizontal counter reset [REQ_HORIZONTAL_COUNTER_RESET]");
    reset_n = 0;
    wait_clk_50();
    check(hc_monitor == 0, "[REQ_HORIZONTAL_COUNTER_RESET] hc should be 0 during reset");
    check(VGA_HS == 1, "[REQ_HORIZONTAL_COUNTER_RESET] VGA_HS should be 1 during reset");
    check(vsenable_monitor == 0, "[REQ_HORIZONTAL_COUNTER_RESET] vsenable should be 0 during reset");
    @(negedge clk_50);
    reset_n = 1;
    #5;
end
endtask

// Test 3: Horizontal sync timing [REQ_HORIZONTAL_SYNC_TIMING]
task test_horizontal_sync();
begin
    integer i;
    $display("Testing horizontal sync timing [REQ_HORIZONTAL_SYNC_TIMING]");
    
    // Wait for hc to reach 0
    while (hc_monitor != 0) wait_clk_25();
    #5; // Additional settle time
    
    // Check hc=0 first
    check(hc_monitor == 0, "[REQ_HORIZONTAL_SYNC_TIMING] hc should be 0 at start");
    check(VGA_HS == 1, "[REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high in visible region");
    
    // Test visible region (1-639)
    for (i = 1; i < 640; i++) begin
        wait_clk_25();
        check(hc_monitor == i, "[REQ_HORIZONTAL_SYNC_TIMING] hc should increment correctly");
        check(VGA_HS == 1, "[REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high in visible region");
    end
    
    // Test front porch (640-655)
    for (i = 640; i < 656; i++) begin
        wait_clk_25();
        check(hc_monitor == i, "[REQ_HORIZONTAL_SYNC_TIMING] hc should be in front porch range");
        check(VGA_HS == 1, "[REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high in front porch");
    end
    
    // Test sync pulse (656-751)
    for (i = 656; i < 752; i++) begin
        wait_clk_25();
        check(hc_monitor == i, "[REQ_HORIZONTAL_SYNC_TIMING] hc should be in sync pulse range");
        check(VGA_HS == 0, "[REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be low in sync pulse");
    end
    
    // Test back porch (752-799)
    for (i = 752; i < 800; i++) begin
        wait_clk_25();
        check(hc_monitor == i, "[REQ_HORIZONTAL_SYNC_TIMING] hc should be in back porch range");
        check(VGA_HS == 1, "[REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high in back porch");
    end
    
    // Test line end
    wait_clk_25();
    check(hc_monitor == 0, "[REQ_HORIZONTAL_SYNC_TIMING] hc should reset to 0");
    check(vsenable_monitor == 1, "[REQ_HORIZONTAL_SYNC_TIMING] vsenable should be asserted at line end");
end
endtask

// Test 4: Vertical counter reset [REQ_VERTICAL_COUNTER_RESET]
task test_vertical_reset();
begin
    $display("Testing vertical counter reset [REQ_VERTICAL_COUNTER_RESET]");
    reset_n = 0;
    wait_clk_50();
    check(vc_monitor == 0, "[REQ_VERTICAL_COUNTER_RESET] vc should be 0 during reset");
    check(VGA_VS == 1, "[REQ_VERTICAL_COUNTER_RESET] VGA_VS should be 1 during reset");
    @(negedge clk_50);
    reset_n = 1;
    #5;
end
endtask

// Test 5: Vertical sync timing [REQ_VERTICAL_SYNC_TIMING]
task test_vertical_sync();
begin
    integer i;
    $display("Testing vertical sync timing [REQ_VERTICAL_SYNC_TIMING]");
    
    // Wait for vc to reach 0
    while (vc_monitor != 0) wait_clk_25();
    #5; // Additional settle time
    
    // Check vc=0 first
    check(vc_monitor == 0, "[REQ_VERTICAL_SYNC_TIMING] vc should be 0 at start");
    check(VGA_VS == 1, "[REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high in visible region");
    
    // Test visible region (1-479)
    for (i = 1; i < 480; i++) begin
        repeat(800) wait_clk_25(); // Wait for one full horizontal line
        check(vc_monitor == i, "[REQ_VERTICAL_SYNC_TIMING] vc should increment correctly");
        check(VGA_VS == 1, "[REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high in visible region");
    end
    
    // Test front porch (480-490)
    for (i = 480; i < 491; i++) begin
        repeat(800) wait_clk_25();
        check(vc_monitor == i, "[REQ_VERTICAL_SYNC_TIMING] vc should be in front porch range");
        check(VGA_VS == 1, "[REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high in front porch");
    end
    
    // Test sync pulse (491-492)
    for (i = 491; i < 493; i++) begin
        repeat(800) wait_clk_25();
        check(vc_monitor == i, "[REQ_VERTICAL_SYNC_TIMING] vc should be in sync pulse range");
        check(VGA_VS == 0, "[REQ_VERTICAL_SYNC_TIMING] VGA_VS should be low in sync pulse");
    end
    
    // Test back porch (493-523)
    for (i = 493; i < 524; i++) begin
        repeat(800) wait_clk_25();
        check(vc_monitor == i, "[REQ_VERTICAL_SYNC_TIMING] vc should be in back porch range");
        check(VGA_VS == 1, "[REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high in back porch");
    end
    
    // Test frame end
    repeat(800) wait_clk_25();
    check(vc_monitor == 0, "[REQ_VERTICAL_SYNC_TIMING] vc should reset to 0");
end
endtask

// Test 6: Pixel output blanking [REQ_PIXEL_OUTPUT_BLANKING]
task test_pixel_blanking();
begin
    integer i;
    $display("Testing pixel output blanking [REQ_PIXEL_OUTPUT_BLANKING]");
    
    // Test during horizontal blanking (hc >= 640)
    while (hc_monitor < 640) wait_clk_25();
    for (i = 0; i < 160; i++) begin
        wait_clk_25();
        check(VGA_R == 0, "[REQ_PIXEL_OUTPUT_BLANKING] VGA_R should be 0 during blanking");
        check(VGA_G == 0, "[REQ_PIXEL_OUTPUT_BLANKING] VGA_G should be 0 during blanking");
        check(VGA_B == 0, "[REQ_PIXEL_OUTPUT_BLANKING] VGA_B should be 0 during blanking");
    end
    
    // Test during vertical blanking (vc >= 480)
    while (vc_monitor < 480) wait_clk_25();
    for (i = 0; i < 44; i++) begin
        repeat(800) wait_clk_25();
        check(VGA_R == 0, "[REQ_PIXEL_OUTPUT_BLANKING] VGA_R should be 0 during vertical blanking");
        check(VGA_G == 0, "[REQ_PIXEL_OUTPUT_BLANKING] VGA_G should be 0 during vertical blanking");
        check(VGA_B == 0, "[REQ_PIXEL_OUTPUT_BLANKING] VGA_B should be 0 during vertical blanking");
    end
end
endtask

// Test 7: Pixel output visible [REQ_PIXEL_OUTPUT_VISIBLE]
task test_pixel_visible();
begin
    integer i, j;
    $display("Testing pixel output visible [REQ_PIXEL_OUTPUT_VISIBLE]");
    
    // Test in visible region with test pattern (hc < 480 && vc < 400)
    while (hc_monitor >= 480 || vc_monitor >= 400) wait_clk_25();
    
    // Check a few positions in the test pattern area
    for (i = 0; i < 10; i++) begin
        for (j = 0; j < 10; j++) begin
            wait_clk_25();
            check(vidon_monitor == 1, "[REQ_PIXEL_OUTPUT_VISIBLE] vidon should be 1 in visible region");
            check(VGA_R == vid_data_monitor[11:8], "[REQ_PIXEL_OUTPUT_VISIBLE] VGA_R should match vid_data");
            check(VGA_G == vid_data_monitor[7:4], "[REQ_PIXEL_OUTPUT_VISIBLE] VGA_G should match vid_data");
            check(VGA_B == vid_data_monitor[3:0], "[REQ_PIXEL_OUTPUT_VISIBLE] VGA_B should match vid_data");
        end
    end
end
endtask

// Test 8: Read address generation [REQ_READ_ADDR_GENERATION]
task test_read_addr();
begin
    integer i, j;
    logic [10:0] expected_addr;
    $display("Testing read address generation [REQ_READ_ADDR_GENERATION]");
    
    // Test active region (hc < 400 && vc < 480)
    while (hc_monitor >= 400 || vc_monitor >= 480) wait_clk_25();
    
    for (i = 0; i < 10; i++) begin
        for (j = 0; j < 10; j++) begin
            wait_clk_25();
            expected_addr = hc_monitor/10 + (vc_monitor/10)*48;
            check(read_addr == expected_addr, "[REQ_READ_ADDR_GENERATION] read_addr should be hc/10 + (vc/10)*48");
            check(vid_data_monitor == 12'd10, "[REQ_READ_ADDR_GENERATION] vid_data should be 10 in active region");
        end
    end
    
    // Test inactive region (hc >= 400 || vc >= 480)
    while (hc_monitor < 400 && vc_monitor < 480) wait_clk_25();
    wait_clk_25();
    check(read_addr == 0, "[REQ_READ_ADDR_GENERATION] read_addr should be 0 in inactive region");
    check(vid_data_monitor == 12'b101010101010, "[REQ_READ_ADDR_GENERATION] vid_data should be 0xAAA in inactive region");
end
endtask

// Test 9: Visible region detection [REQ_VISIBLE_REGION_DETECTION]
task test_visible_region();
begin
    $display("Testing visible region detection [REQ_VISIBLE_REGION_DETECTION]");
    
    // Test visible region
    while (hc_monitor >= 640 || vc_monitor >= 480) wait_clk_25();
    wait_clk_25();
    check(vidon_monitor == 1, "[REQ_VISIBLE_REGION_DETECTION] vidon should be 1 in visible region");
    
    // Test non-visible region
    while (hc_monitor < 640 && vc_monitor < 480) wait_clk_25();
    wait_clk_25();
    check(vidon_monitor == 0, "[REQ_VISIBLE_REGION_DETECTION] vidon should be 0 in non-visible region");
end
endtask

// Test 10: LED status output [REQ_LED_STATUS_OUTPUT]
task test_led_status();
begin
    $display("Testing LED status output [REQ_LED_STATUS_OUTPUT]");
    
    // Test switch status
    SW = 9'b101010101;
    wait_clk_50();
    check(LEDR[8:0] == SW, "[REQ_LED_STATUS_OUTPUT] LEDR[8:0] should mirror SW");
    
    // Test reset status
    reset_n = 0;
    wait_clk_50();
    check(LEDR[9] == 0, "[REQ_LED_STATUS_OUTPUT] LEDR[9] should be 0 when reset is low");
    @(negedge clk_50);
    reset_n = 1;
    #5;
    wait_clk_50();
    check(LEDR[9] == 1, "[REQ_LED_STATUS_OUTPUT] LEDR[9] should be 1 when reset is high");
    
    // Test different switch values
    SW = 9'b010101010;
    wait_clk_50();
    check(LEDR[8:0] == SW, "[REQ_LED_STATUS_OUTPUT] LEDR[8:0] should mirror SW");
end
endtask

// Main test sequence
initial begin
    // Initialize signals
    reset_n = 1;
    SW = 9'b0;
    pixel = 3'b0;
    read_data = 3'b0;
    
    // Run all tests
    test_reset_clk_div();
    test_horizontal_reset();
    test_horizontal_sync();
    test_vertical_reset();
    test_vertical_sync();
    test_pixel_blanking();
    test_pixel_visible();
    test_read_addr();
    test_visible_region();
    test_led_status();
    
    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
