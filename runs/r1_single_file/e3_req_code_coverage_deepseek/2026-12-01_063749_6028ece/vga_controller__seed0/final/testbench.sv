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

// Internal monitoring signals
logic clk_25_monitor;
logic [10:0] hc_monitor;
logic [9:0] vc_monitor;
logic vsenable_monitor;
logic vidon_monitor;
logic [11:0] vid_data_monitor;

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

// Monitor internal signals via hierarchical reference
assign clk_25_monitor = dut.clk_25;
assign hc_monitor = dut.hc;
assign vc_monitor = dut.vc;
assign vsenable_monitor = dut.vsenable;
assign vidon_monitor = dut.vidon;
assign vid_data_monitor = dut.vid_data;

// Clock generation - 50MHz (20ns period)
initial clk_50 = 0;
always #10 clk_50 = ~clk_50;

// Test control
int error_count = 0;
int test_count = 0;

// Task to check a condition
task check_condition(input string test_name, input bit condition);
    test_count++;
    if (!condition) begin
        $display("FAIL: %s", test_name);
        $fatal(1, "FAIL: %s", test_name);
    end
endtask

// Task to wait for rising edge of clk_25
task wait_clk_25_edge;
    @(posedge clk_25_monitor);
endtask

// Task to wait for falling edge of clk_25
task wait_clk_25_fall;
    @(negedge clk_25_monitor);
endtask

// Task to apply reset
task apply_reset;
    reset_n = 0;
    SW = 9'b0;
    pixel = 3'b0;
    read_data = 3'b0;
    repeat (5) @(posedge clk_50);
    #1;
    reset_n = 1;
    #1;
endtask

// Task to sample DUT outputs after settling
task sample_outputs;
    #1; // Small delay to allow combinational logic to settle
endtask

// Test 1: [REQ_CLK_DIV_RESET] - Reset clears clk_25
task test_clk_div_reset;
    $display("Testing [REQ_CLK_DIV_RESET]...");
    
    // Apply reset
    reset_n = 0;
    SW = 9'b0;
    pixel = 3'b0;
    read_data = 3'b0;
    repeat (5) @(posedge clk_50);
    #1;
    
    // Check clk_25 is 0 during reset
    check_condition("[REQ_CLK_DIV_RESET] clk_25 cleared during reset", clk_25_monitor == 0);
    
    // Release reset
    reset_n = 1;
    #1;
    
    // Check clk_25 toggles after reset
    wait_clk_25_edge;
    sample_outputs;
    check_condition("[REQ_CLK_DIV_RESET] clk_25 toggles high after reset", clk_25_monitor == 1);
    wait_clk_25_fall;
    sample_outputs;
    check_condition("[REQ_CLK_DIV_RESET] clk_25 toggles low after reset", clk_25_monitor == 0);
    wait_clk_25_edge;
    sample_outputs;
    check_condition("[REQ_CLK_DIV_RESET] clk_25 toggles high again", clk_25_monitor == 1);
    
    $display("PASS: [REQ_CLK_DIV_RESET]");
endtask

// Test 2: [REQ_HORIZONTAL_COUNTER_RESET] - Reset clears hc, VGA_HS, vsenable
task test_horizontal_counter_reset;
    $display("Testing [REQ_HORIZONTAL_COUNTER_RESET]...");
    
    // Apply reset
    reset_n = 0;
    repeat (5) @(posedge clk_50);
    #1;
    
    check_condition("[REQ_HORIZONTAL_COUNTER_RESET] hc cleared", hc_monitor == 0);
    check_condition("[REQ_HORIZONTAL_COUNTER_RESET] VGA_HS deasserted", VGA_HS == 1);
    check_condition("[REQ_HORIZONTAL_COUNTER_RESET] vsenable cleared", vsenable_monitor == 0);
    
    reset_n = 1;
    $display("PASS: [REQ_HORIZONTAL_COUNTER_RESET]");
endtask

// Test 3: [REQ_HORIZONTAL_SYNC_TIMING] - Horizontal sync timing
task test_horizontal_sync_timing;
    int i;
    logic [10:0] expected_hc;
    $display("Testing [REQ_HORIZONTAL_SYNC_TIMING]...");
    
    // Reset and start
    apply_reset;
    
    // Wait for first clock edge after reset
    wait_clk_25_edge;
    sample_outputs;
    
    // Check visible region (hc < 640)
    for (i = 0; i < 640; i++) begin
        expected_hc = i;
        check_condition($sformatf("[REQ_HORIZONTAL_SYNC_TIMING] hc=%0d in visible region", i), hc_monitor == expected_hc);
        check_condition($sformatf("[REQ_HORIZONTAL_SYNC_TIMING] VGA_HS high at hc=%0d", i), VGA_HS == 1);
        check_condition($sformatf("[REQ_HORIZONTAL_SYNC_TIMING] vsenable low at hc=%0d", i), vsenable_monitor == 0);
        wait_clk_25_edge;
        sample_outputs;
    end
    
    // Check front porch (640 <= hc < 656)
    for (i = 640; i < 656; i++) begin
        expected_hc = i;
        check_condition($sformatf("[REQ_HORIZONTAL_SYNC_TIMING] hc=%0d in front porch", i), hc_monitor == expected_hc);
        check_condition($sformatf("[REQ_HORIZONTAL_SYNC_TIMING] VGA_HS high at hc=%0d", i), VGA_HS == 1);
        wait_clk_25_edge;
        sample_outputs;
    end
    
    // Check sync pulse (656 <= hc < 752)
    for (i = 656; i < 752; i++) begin
        expected_hc = i;
        check_condition($sformatf("[REQ_HORIZONTAL_SYNC_TIMING] hc=%0d in sync pulse", i), hc_monitor == expected_hc);
        check_condition($sformatf("[REQ_HORIZONTAL_SYNC_TIMING] VGA_HS low at hc=%0d", i), VGA_HS == 0);
        wait_clk_25_edge;
        sample_outputs;
    end
    
    // Check back porch (752 <= hc < 800)
    for (i = 752; i < 800; i++) begin
        expected_hc = i;
        check_condition($sformatf("[REQ_HORIZONTAL_SYNC_TIMING] hc=%0d in back porch", i), hc_monitor == expected_hc);
        check_condition($sformatf("[REQ_HORIZONTAL_SYNC_TIMING] VGA_HS high at hc=%0d", i), VGA_HS == 1);
        wait_clk_25_edge;
        sample_outputs;
    end
    
    // Check line end (hc == 799, last back porch count)
    expected_hc = 799;
    check_condition("[REQ_HORIZONTAL_SYNC_TIMING] hc=799 at line end", hc_monitor == expected_hc);
    check_condition("[REQ_HORIZONTAL_SYNC_TIMING] VGA_HS high at hc=799", VGA_HS == 1);
    
    // Check reset to 0 and vsenable assertion
    wait_clk_25_edge;
    sample_outputs;
    check_condition("[REQ_HORIZONTAL_SYNC_TIMING] hc resets to 0", hc_monitor == 0);
    check_condition("[REQ_HORIZONTAL_SYNC_TIMING] vsenable asserted at line end", vsenable_monitor == 1);
    
    $display("PASS: [REQ_HORIZONTAL_SYNC_TIMING]");
endtask

// Test 4: [REQ_VERTICAL_COUNTER_RESET] - Reset clears vc and VGA_VS
task test_vertical_counter_reset;
    $display("Testing [REQ_VERTICAL_COUNTER_RESET]...");
    
    // Apply reset
    reset_n = 0;
    repeat (5) @(posedge clk_50);
    #1;
    
    check_condition("[REQ_VERTICAL_COUNTER_RESET] vc cleared", vc_monitor == 0);
    check_condition("[REQ_VERTICAL_COUNTER_RESET] VGA_VS deasserted", VGA_VS == 1);
    
    reset_n = 1;
    $display("PASS: [REQ_VERTICAL_COUNTER_RESET]");
endtask

// Test 5: [REQ_VERTICAL_SYNC_TIMING] - Vertical sync timing
task test_vertical_sync_timing;
    int i;
    logic [9:0] expected_vc;
    $display("Testing [REQ_VERTICAL_SYNC_TIMING]...");
    
    // Reset and start
    apply_reset;
    
    // Check visible region (vc < 480)
    for (i = 0; i < 480; i++) begin
        // Wait for vsenable to increment vc
        while (vc_monitor != i) begin
            wait_clk_25_edge;
            sample_outputs;
        end
        expected_vc = i;
        check_condition($sformatf("[REQ_VERTICAL_SYNC_TIMING] vc=%0d in visible region", i), vc_monitor == expected_vc);
        check_condition($sformatf("[REQ_VERTICAL_SYNC_TIMING] VGA_VS high at vc=%0d", i), VGA_VS == 1);
    end
    
    // Check front porch (480 <= vc < 491)
    for (i = 480; i < 491; i++) begin
        while (vc_monitor != i) begin
            wait_clk_25_edge;
            sample_outputs;
        end
        expected_vc = i;
        check_condition($sformatf("[REQ_VERTICAL_SYNC_TIMING] vc=%0d in front porch", i), vc_monitor == expected_vc);
        check_condition($sformatf("[REQ_VERTICAL_SYNC_TIMING] VGA_VS high at vc=%0d", i), VGA_VS == 1);
    end
    
    // Check sync pulse (491 <= vc < 493)
    for (i = 491; i < 493; i++) begin
        while (vc_monitor != i) begin
            wait_clk_25_edge;
            sample_outputs;
        end
        expected_vc = i;
        check_condition($sformatf("[REQ_VERTICAL_SYNC_TIMING] vc=%0d in sync pulse", i), vc_monitor == expected_vc);
        check_condition($sformatf("[REQ_VERTICAL_SYNC_TIMING] VGA_VS low at vc=%0d", i), VGA_VS == 0);
    end
    
    // Check back porch (493 <= vc < 524)
    for (i = 493; i < 524; i++) begin
        while (vc_monitor != i) begin
            wait_clk_25_edge;
            sample_outputs;
        end
        expected_vc = i;
        check_condition($sformatf("[REQ_VERTICAL_SYNC_TIMING] vc=%0d in back porch", i), vc_monitor == expected_vc);
        check_condition($sformatf("[REQ_VERTICAL_SYNC_TIMING] VGA_VS high at vc=%0d", i), VGA_VS == 1);
    end
    
    // Check frame end (vc == 523, last back porch count)
    while (vc_monitor != 523) begin
        wait_clk_25_edge;
        sample_outputs;
    end
    expected_vc = 523;
    check_condition("[REQ_VERTICAL_SYNC_TIMING] vc=523 at frame end", vc_monitor == expected_vc);
    check_condition("[REQ_VERTICAL_SYNC_TIMING] VGA_VS high at vc=523", VGA_VS == 1);
    
    // Check reset to 0
    while (vc_monitor != 0) begin
        wait_clk_25_edge;
        sample_outputs;
    end
    check_condition("[REQ_VERTICAL_SYNC_TIMING] vc resets to 0", vc_monitor == 0);
    
    $display("PASS: [REQ_VERTICAL_SYNC_TIMING]");
endtask

// Test 6: [REQ_PIXEL_OUTPUT_BLANKING] - RGB outputs zero during blanking
task test_pixel_output_blanking;
    int i;
    $display("Testing [REQ_PIXEL_OUTPUT_BLANKING]...");
    
    // Reset and start
    apply_reset;
    
    // Check blanking during horizontal blanking (hc >= 640)
    // Wait until we're in horizontal blanking
    while (hc_monitor < 640) begin
        wait_clk_25_edge;
        sample_outputs;
    end
    
    // Check RGB outputs are zero during blanking
    for (i = 0; i < 100; i++) begin
        if (hc_monitor >= 640) begin
            check_condition("[REQ_PIXEL_OUTPUT_BLANKING] VGA_R=0 during blanking", VGA_R == 0);
            check_condition("[REQ_PIXEL_OUTPUT_BLANKING] VGA_G=0 during blanking", VGA_G == 0);
            check_condition("[REQ_PIXEL_OUTPUT_BLANKING] VGA_B=0 during blanking", VGA_B == 0);
        end
        wait_clk_25_edge;
        sample_outputs;
    end
    
    // Check blanking during vertical blanking (vc >= 480)
    // Wait until we're in vertical blanking
    while (vc_monitor < 480) begin
        wait_clk_25_edge;
        sample_outputs;
    end
    
    // Check RGB outputs are zero during vertical blanking
    for (i = 0; i < 100; i++) begin
        if (vc_monitor >= 480) begin
            check_condition("[REQ_PIXEL_OUTPUT_BLANKING] VGA_R=0 during vblank", VGA_R == 0);
            check_condition("[REQ_PIXEL_OUTPUT_BLANKING] VGA_G=0 during vblank", VGA_G == 0);
            check_condition("[REQ_PIXEL_OUTPUT_BLANKING] VGA_B=0 during vblank", VGA_B == 0);
        end
        wait_clk_25_edge;
        sample_outputs;
    end
    
    $display("PASS: [REQ_PIXEL_OUTPUT_BLANKING]");
endtask

// Test 7: [REQ_PIXEL_OUTPUT_VISIBLE] - RGB outputs from vid_data in visible region
task test_pixel_output_visible;
    int i;
    logic [3:0] expected_r, expected_g, expected_b;
    $display("Testing [REQ_PIXEL_OUTPUT_VISIBLE]...");
    
    // Reset and start
    apply_reset;
    
    // Check visible region with test pattern (hc < 480 && vc < 400)
    // Wait until we're in the test pattern area
    while (!(hc_monitor < 480 && vc_monitor < 400)) begin
        wait_clk_25_edge;
        sample_outputs;
    end
    
    // Check RGB outputs match vid_data
    for (i = 0; i < 100; i++) begin
        if (hc_monitor < 480 && vc_monitor < 400) begin
            expected_r = vid_data_monitor[11:8];
            expected_g = vid_data_monitor[7:4];
            expected_b = vid_data_monitor[3:0];
            check_condition("[REQ_PIXEL_OUTPUT_VISIBLE] VGA_R matches vid_data[11:8]", VGA_R == expected_r);
            check_condition("[REQ_PIXEL_OUTPUT_VISIBLE] VGA_G matches vid_data[7:4]", VGA_G == expected_g);
            check_condition("[REQ_PIXEL_OUTPUT_VISIBLE] VGA_B matches vid_data[3:0]", VGA_B == expected_b);
        end
        wait_clk_25_edge;
        sample_outputs;
    end
    
    $display("PASS: [REQ_PIXEL_OUTPUT_VISIBLE]");
endtask

// Test 8: [REQ_READ_ADDR_GENERATION] - read_addr calculation
task test_read_addr_generation;
    int i;
    int expected_addr;
    logic [10:0] expected_addr_logic;
    $display("Testing [REQ_READ_ADDR_GENERATION]...");
    
    // Reset and start
    apply_reset;
    
    // Check read_addr in active area (hc < 400 && vc < 480)
    // Wait until we're in the read address generation area
    while (!(hc_monitor < 400 && vc_monitor < 480)) begin
        wait_clk_25_edge;
        sample_outputs;
    end
    
    // Check read_addr calculation
    for (i = 0; i < 100; i++) begin
        if (hc_monitor < 400 && vc_monitor < 480) begin
            expected_addr = (hc_monitor / 10) + ((vc_monitor / 10) * 48);
            expected_addr_logic = expected_addr;
            check_condition("[REQ_READ_ADDR_GENERATION] read_addr calculated correctly", 
                           read_addr == expected_addr_logic);
            check_condition("[REQ_READ_ADDR_GENERATION] vid_data=12'd10 in active area", 
                           vid_data_monitor == 12'd10);
        end
        wait_clk_25_edge;
        sample_outputs;
    end
    
    // Check read_addr in inactive area (hc >= 400 || vc >= 480)
    // Wait until we're in the inactive area
    while (!(hc_monitor >= 400 || vc_monitor >= 480)) begin
        wait_clk_25_edge;
        sample_outputs;
    end
    
    // Check read_addr is 0 and vid_data is default
    for (i = 0; i < 100; i++) begin
        if (hc_monitor >= 400 || vc_monitor >= 480) begin
            check_condition("[REQ_READ_ADDR_GENERATION] read_addr=0 in inactive area", read_addr == 0);
            check_condition("[REQ_READ_ADDR_GENERATION] vid_data=12'b101010101010 in inactive area", 
                           vid_data_monitor == 12'b101010101010);
        end
        wait_clk_25_edge;
        sample_outputs;
    end
    
    $display("PASS: [REQ_READ_ADDR_GENERATION]");
endtask

// Test 9: [REQ_VISIBLE_REGION_DETECTION] - vidon signal
task test_visible_region_detection;
    int i;
    $display("Testing [REQ_VISIBLE_REGION_DETECTION]...");
    
    // Reset and start
    apply_reset;
    
    // Check vidon in visible region (hc < 640 && vc < 480)
    // Wait until we're in visible region
    while (!(hc_monitor < 640 && vc_monitor < 480)) begin
        wait_clk_25_edge;
        sample_outputs;
    end
    
    // Check vidon is asserted
    for (i = 0; i < 100; i++) begin
        if (hc_monitor < 640 && vc_monitor < 480) begin
            check_condition("[REQ_VISIBLE_REGION_DETECTION] vidon asserted in visible region", vidon_monitor == 1);
        end
        wait_clk_25_edge;
        sample_outputs;
    end
    
    // Check vidon in non-visible region (hc >= 640 || vc >= 480)
    // Wait until we're in non-visible region
    while (!(hc_monitor >= 640 || vc_monitor >= 480)) begin
        wait_clk_25_edge;
        sample_outputs;
    end
    
    // Check vidon is deasserted
    for (i = 0; i < 100; i++) begin
        if (hc_monitor >= 640 || vc_monitor >= 480) begin
            check_condition("[REQ_VISIBLE_REGION_DETECTION] vidon deasserted in non-visible region", vidon_monitor == 0);
        end
        wait_clk_25_edge;
        sample_outputs;
    end
    
    $display("PASS: [REQ_VISIBLE_REGION_DETECTION]");
endtask

// Test 10: [REQ_LED_STATUS_OUTPUT] - LEDR reflects SW and reset_n
task test_led_status_output;
    int i;
    logic [8:0] sw_val;
    logic [8:0] expected_sw;
    $display("Testing [REQ_LED_STATUS_OUTPUT]...");
    
    // Test with various SW values
    for (i = 0; i < 512; i += 37) begin
        sw_val = i[8:0];
        expected_sw = sw_val;
        
        // Apply reset
        reset_n = 0;
        SW = sw_val;
        repeat (5) @(posedge clk_50);
        #1;
        
        // Check LEDR during reset
        check_condition("[REQ_LED_STATUS_OUTPUT] LEDR[9]=0 during reset", LEDR[9] == 0);
        check_condition($sformatf("[REQ_LED_STATUS_OUTPUT] LEDR[8:0]=%0d during reset", i), 
                       LEDR[8:0] == expected_sw);
        
        // Release reset
        reset_n = 1;
        #1;
        
        // Check LEDR after reset
        check_condition("[REQ_LED_STATUS_OUTPUT] LEDR[9]=1 after reset", LEDR[9] == 1);
        check_condition($sformatf("[REQ_LED_STATUS_OUTPUT] LEDR[8:0]=%0d after reset", i), 
                       LEDR[8:0] == expected_sw);
    end
    
    // Test reset status specifically
    reset_n = 0;
    SW = 9'b101010101;
    repeat (5) @(posedge clk_50);
    #1;
    check_condition("[REQ_LED_STATUS_OUTPUT] LEDR[9]=0 during reset", LEDR[9] == 0);
    check_condition("[REQ_LED_STATUS_OUTPUT] LEDR[8:0]=SW during reset", LEDR[8:0] == 9'b101010101);
    
    reset_n = 1;
    #1;
    check_condition("[REQ_LED_STATUS_OUTPUT] LEDR[9]=1 after reset", LEDR[9] == 1);
    check_condition("[REQ_LED_STATUS_OUTPUT] LEDR[8:0]=SW after reset", LEDR[8:0] == 9'b101010101);
    
    $display("PASS: [REQ_LED_STATUS_OUTPUT]");
endtask

// Main test sequence
initial begin
    $display("Starting VGA Controller Testbench...");
    
    // Initialize inputs
    reset_n = 0;
    SW = 9'b0;
    pixel = 3'b0;
    read_data = 3'b0;
    
    // Run all tests
    test_clk_div_reset;
    test_horizontal_counter_reset;
    test_horizontal_sync_timing;
    test_vertical_counter_reset;
    test_vertical_sync_timing;
    test_pixel_output_blanking;
    test_pixel_output_visible;
    test_read_addr_generation;
    test_visible_region_detection;
    test_led_status_output;
    
    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #10000000; // 10ms timeout
    $display("TIMEOUT: Testbench exceeded time limit");
    $fatal(1, "TIMEOUT: Testbench exceeded time limit");
end

endmodule
