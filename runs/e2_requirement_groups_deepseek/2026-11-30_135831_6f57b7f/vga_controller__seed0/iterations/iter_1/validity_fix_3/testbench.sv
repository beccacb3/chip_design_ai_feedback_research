module tb_vga_controller;

  // Clock and reset
  reg clk_50 = 0;
  reg reset_n = 0;
  
  // DUT inputs
  reg [8:0] SW;
  reg [2:0] pixel;
  reg [2:0] read_data;
  
  // DUT outputs
  wire [3:0] VGA_R;
  wire [3:0] VGA_G;
  wire [3:0] VGA_B;
  wire [9:0] LEDR;
  wire VGA_VS;
  wire VGA_HS;
  wire [10:0] read_addr;
  
  // Internal signals for monitoring
  logic clk_25_monitor;
  logic [9:0] hc_monitor;
  logic [9:0] vc_monitor;
  logic vsenable_monitor;
  logic vidon_monitor;
  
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
  
  // Clock generation - 50MHz (20ns period)
  always #10 clk_50 = ~clk_50;
  
  // Test control
  integer error_count = 0;
  integer test_count = 0;
  
  // Task to check a condition
  task check_condition(input bit condition, input string message);
    begin
      test_count++;
      if (!condition) begin
        $display("FAIL: %s", message);
        $fatal(1, "FAIL: %s", message);
      end
    end
  endtask
  
  // Task to wait for a specific hc value
  task wait_for_hc(input [9:0] target_hc);
    begin
      wait (hc_monitor == target_hc);
      #1; // Small delay to allow outputs to settle
    end
  endtask
  
  // Task to wait for a specific vc value
  task wait_for_vc(input [9:0] target_vc);
    begin
      wait (vc_monitor == target_vc);
      #1;
    end
  endtask
  
  // Task to wait for a specific (hc, vc) combination
  task wait_for_position(input [9:0] target_hc, input [9:0] target_vc);
    begin
      wait (hc_monitor == target_hc && vc_monitor == target_vc);
      #1;
    end
  endtask
  
  // Task to check reset behavior
  task check_reset();
    begin
      // [REQ_CLK_DIV_RESET] reset_active
      check_condition(clk_25_monitor === 0, "[REQ_CLK_DIV_RESET] clk_25 should be 0 during reset");
      
      // [REQ_HORIZONTAL_COUNTER_RESET] reset_active
      check_condition(hc_monitor === 0, "[REQ_HORIZONTAL_COUNTER_RESET] hc should be 0 during reset");
      check_condition(VGA_HS === 1, "[REQ_HORIZONTAL_COUNTER_RESET] VGA_HS should be 1 during reset");
      check_condition(vsenable_monitor === 0, "[REQ_HORIZONTAL_COUNTER_RESET] vsenable should be 0 during reset");
      
      // [REQ_VERTICAL_COUNTER_RESET] reset_active
      check_condition(vc_monitor === 0, "[REQ_VERTICAL_COUNTER_RESET] vc should be 0 during reset");
      check_condition(VGA_VS === 1, "[REQ_VERTICAL_COUNTER_RESET] VGA_VS should be 1 during reset");
      
      // [REQ_LED_STATUS_OUTPUT] reset_status
      check_condition(LEDR[9] === 0, "[REQ_LED_STATUS_OUTPUT] LEDR[9] should be 0 during reset");
    end
  endtask
  
  // Task to check horizontal sync timing
  task check_hsync_timing();
    integer i;
    begin
      // [REQ_HORIZONTAL_SYNC_TIMING] visible_region
      wait_for_position(0, 0);
      check_condition(VGA_HS === 1, "[REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high in visible region");
      
      // Check visible region (0-639)
      for (i = 0; i < 640; i = i + 1) begin
        wait_for_hc(i);
        check_condition(VGA_HS === 1, $sformatf("[REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high at hc=%0d", i));
      end
      
      // [REQ_HORIZONTAL_SYNC_TIMING] front_porch (640-655)
      for (i = 640; i < 656; i = i + 1) begin
        wait_for_hc(i);
        check_condition(VGA_HS === 1, $sformatf("[REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high in front porch at hc=%0d", i));
      end
      
      // [REQ_HORIZONTAL_SYNC_TIMING] sync_pulse (656-751)
      for (i = 656; i < 752; i = i + 1) begin
        wait_for_hc(i);
        check_condition(VGA_HS === 0, $sformatf("[REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be low in sync pulse at hc=%0d", i));
      end
      
      // [REQ_HORIZONTAL_SYNC_TIMING] back_porch (752-799)
      for (i = 752; i < 800; i = i + 1) begin
        wait_for_hc(i);
        check_condition(VGA_HS === 1, $sformatf("[REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high in back porch at hc=%0d", i));
      end
      
      // [REQ_HORIZONTAL_SYNC_TIMING] last_back_porch_count
      wait_for_hc(799);
      check_condition(VGA_HS === 1, "[REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high at hc=799");
      
      // [REQ_HORIZONTAL_SYNC_TIMING] line_end
      wait_for_hc(0);
      check_condition(vsenable_monitor === 1, "[REQ_HORIZONTAL_SYNC_TIMING] vsenable should be asserted after hc wraps to 0");
    end
  endtask
  
  // Task to check vertical sync timing
  task check_vsync_timing();
    integer i;
    begin
      // [REQ_VERTICAL_SYNC_TIMING] visible_region
      wait_for_position(0, 0);
      check_condition(VGA_VS === 1, "[REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high in visible region");
      
      // Check visible region (0-479)
      for (i = 0; i < 480; i = i + 1) begin
        wait_for_vc(i);
        check_condition(VGA_VS === 1, $sformatf("[REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=%0d", i));
      end
      
      // [REQ_VERTICAL_SYNC_TIMING] front_porch (480-490)
      for (i = 480; i < 491; i = i + 1) begin
        wait_for_vc(i);
        check_condition(VGA_VS === 1, $sformatf("[REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high in front porch at vc=%0d", i));
      end
      
      // [REQ_VERTICAL_SYNC_TIMING] sync_pulse (491-492)
      for (i = 491; i < 493; i = i + 1) begin
        wait_for_vc(i);
        check_condition(VGA_VS === 0, $sformatf("[REQ_VERTICAL_SYNC_TIMING] VGA_VS should be low in sync pulse at vc=%0d", i));
      end
      
      // [REQ_VERTICAL_SYNC_TIMING] back_porch (493-523)
      for (i = 493; i < 524; i = i + 1) begin
        wait_for_vc(i);
        check_condition(VGA_VS === 1, $sformatf("[REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high in back porch at vc=%0d", i));
      end
      
      // [REQ_VERTICAL_SYNC_TIMING] last_back_porch_count
      wait_for_vc(523);
      check_condition(VGA_VS === 1, "[REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=523");
      
      // [REQ_VERTICAL_SYNC_TIMING] frame_end
      wait_for_vc(0);
      check_condition(VGA_VS === 1, "[REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high after vc wraps to 0");
    end
  endtask
  
  // Task to check pixel output blanking
  task check_blanking();
    begin
      // [REQ_PIXEL_OUTPUT_BLANKING] blanking_period
      // Check during horizontal blanking (hc >= 640)
      wait_for_position(640, 0);
      check_condition(VGA_R === 0, "[REQ_PIXEL_OUTPUT_BLANKING] VGA_R should be 0 during blanking");
      check_condition(VGA_G === 0, "[REQ_PIXEL_OUTPUT_BLANKING] VGA_G should be 0 during blanking");
      check_condition(VGA_B === 0, "[REQ_PIXEL_OUTPUT_BLANKING] VGA_B should be 0 during blanking");
      
      // Check during vertical blanking (vc >= 480)
      wait_for_position(0, 480);
      check_condition(VGA_R === 0, "[REQ_PIXEL_OUTPUT_BLANKING] VGA_R should be 0 during vertical blanking");
      check_condition(VGA_G === 0, "[REQ_PIXEL_OUTPUT_BLANKING] VGA_G should be 0 during vertical blanking");
      check_condition(VGA_B === 0, "[REQ_PIXEL_OUTPUT_BLANKING] VGA_B should be 0 during vertical blanking");
      
      // [REQ_PIXEL_OUTPUT_BLANKING] visible_outside_pattern
      // Check in visible region but outside test pattern (hc >= 480 && hc < 640)
      wait_for_position(500, 100);
      check_condition(VGA_R === 0, "[REQ_PIXEL_OUTPUT_BLANKING] VGA_R should be 0 outside test pattern");
      check_condition(VGA_G === 0, "[REQ_PIXEL_OUTPUT_BLANKING] VGA_G should be 0 outside test pattern");
      check_condition(VGA_B === 0, "[REQ_PIXEL_OUTPUT_BLANKING] VGA_B should be 0 outside test pattern");
    end
  endtask
  
  // Task to check pixel output in visible region
  task check_visible_pixel();
    reg [11:0] expected_vid_data;
    begin
      // [REQ_PIXEL_OUTPUT_VISIBLE] test_pattern_area
      // Check in test pattern area (hc < 480 && vc < 400)
      wait_for_position(100, 100);
      expected_vid_data = 12'd10; // Default vid_data in read_addr active area
      check_condition(VGA_R === expected_vid_data[11:8], "[REQ_PIXEL_OUTPUT_VISIBLE] VGA_R should match vid_data[11:8]");
      check_condition(VGA_G === expected_vid_data[7:4], "[REQ_PIXEL_OUTPUT_VISIBLE] VGA_G should match vid_data[7:4]");
      check_condition(VGA_B === expected_vid_data[3:0], "[REQ_PIXEL_OUTPUT_VISIBLE] VGA_B should match vid_data[3:0]");
      
      // Check another position in test pattern
      wait_for_position(200, 200);
      expected_vid_data = 12'd10;
      check_condition(VGA_R === expected_vid_data[11:8], "[REQ_PIXEL_OUTPUT_VISIBLE] VGA_R should match vid_data[11:8] at hc=200");
      check_condition(VGA_G === expected_vid_data[7:4], "[REQ_PIXEL_OUTPUT_VISIBLE] VGA_G should match vid_data[7:4] at hc=200");
      check_condition(VGA_B === expected_vid_data[3:0], "[REQ_PIXEL_OUTPUT_VISIBLE] VGA_B should match vid_data[3:0] at hc=200");
    end
  endtask
  
  // Task to check read address generation
  task check_read_addr();
    reg [10:0] expected_addr;
    begin
      // [REQ_READ_ADDR_GENERATION] read_addr_active
      // Check in read address area (hc < 400 && vc < 480)
      wait_for_position(100, 100);
      expected_addr = 100/10 + (100/10)*48;
      check_condition(read_addr === expected_addr, $sformatf("[REQ_READ_ADDR_GENERATION] read_addr should be %0d at hc=100, vc=100", expected_addr));
      
      wait_for_position(399, 479);
      expected_addr = 399/10 + (479/10)*48;
      check_condition(read_addr === expected_addr, $sformatf("[REQ_READ_ADDR_GENERATION] read_addr should be %0d at hc=399, vc=479", expected_addr));
      
      // [REQ_READ_ADDR_GENERATION] read_addr_inactive
      // Check outside read address area (hc >= 400)
      wait_for_position(400, 100);
      check_condition(read_addr === 0, "[REQ_READ_ADDR_GENERATION] read_addr should be 0 when hc >= 400");
      
      // Check outside read address area (vc >= 480)
      wait_for_position(100, 480);
      check_condition(read_addr === 0, "[REQ_READ_ADDR_GENERATION] read_addr should be 0 when vc >= 480");
    end
  endtask
  
  // Task to check visible region detection
  task check_vidon();
    begin
      // [REQ_VISIBLE_REGION_DETECTION] visible_region
      wait_for_position(0, 0);
      check_condition(vidon_monitor === 1, "[REQ_VISIBLE_REGION_DETECTION] vidon should be 1 in visible region");
      
      wait_for_position(639, 479);
      check_condition(vidon_monitor === 1, "[REQ_VISIBLE_REGION_DETECTION] vidon should be 1 at hc=639, vc=479");
      
      // [REQ_VISIBLE_REGION_DETECTION] non_visible_region
      wait_for_position(640, 0);
      check_condition(vidon_monitor === 0, "[REQ_VISIBLE_REGION_DETECTION] vidon should be 0 when hc >= 640");
      
      wait_for_position(0, 480);
      check_condition(vidon_monitor === 0, "[REQ_VISIBLE_REGION_DETECTION] vidon should be 0 when vc >= 480");
    end
  endtask
  
  // Task to check LED status output
  task check_led_status();
    begin
      // [REQ_LED_STATUS_OUTPUT] switch_status
      SW = 9'b101010101;
      #1;
      check_condition(LEDR[8:0] === SW, "[REQ_LED_STATUS_OUTPUT] LEDR[8:0] should mirror SW");
      
      SW = 9'b010101010;
      #1;
      check_condition(LEDR[8:0] === SW, "[REQ_LED_STATUS_OUTPUT] LEDR[8:0] should mirror SW after change");
      
      // [REQ_LED_STATUS_OUTPUT] reset_status
      reset_n = 0;
      @(posedge clk_50);
      #1;
      check_condition(LEDR[9] === 0, "[REQ_LED_STATUS_OUTPUT] LEDR[9] should be 0 during reset");
      
      reset_n = 1;
      @(posedge clk_50);
      #1;
      check_condition(LEDR[9] === 1, "[REQ_LED_STATUS_OUTPUT] LEDR[9] should be 1 after reset");
    end
  endtask
  
  // Task to check clock division
  task check_clock_div();
    integer toggle_count;
    logic prev_clk_25;
    begin
      // [REQ_CLK_DIV_RESET] clock_toggle
      // Count toggles over 10 clock cycles
      toggle_count = 0;
      prev_clk_25 = clk_25_monitor;
      
      repeat (10) begin
        @(posedge clk_50);
        #1;
        if (clk_25_monitor !== prev_clk_25) begin
          toggle_count++;
          prev_clk_25 = clk_25_monitor;
        end
      end
      
      // Should toggle 5 times in 10 clock cycles (divide by 2)
      check_condition(toggle_count == 5, $sformatf("[REQ_CLK_DIV_RESET] clk_25 should toggle 5 times in 10 clk_50 cycles, got %0d", toggle_count));
    end
  endtask
  
  // Main test sequence
  initial begin
    // Initialize inputs
    SW = 9'b000000000;
    pixel = 3'b000;
    read_data = 3'b000;
    
    // Apply reset
    reset_n = 0;
    
    // Wait for multiple clock cycles to ensure reset propagates through the divided clock
    // Need to wait for at least one clk_25 cycle to ensure reset is captured
    repeat (10) @(posedge clk_50);
    #1; // Small delay to allow outputs to settle
    
    // Check reset behavior after sufficient clock cycles
    check_reset();
    
    // Keep reset asserted for a few more clock cycles
    repeat (5) @(posedge clk_50);
    #1;
    
    // Release reset
    reset_n = 1;
    @(posedge clk_50);
    #1;
    
    // Wait for the first clk_25 edge to ensure counters start properly
    wait (clk_25_monitor === 1);
    #1;
    
    // Check clock division
    check_clock_div();
    
    // Check horizontal sync timing
    check_hsync_timing();
    
    // Check vertical sync timing
    check_vsync_timing();
    
    // Check pixel output blanking
    check_blanking();
    
    // Check pixel output in visible region
    check_visible_pixel();
    
    // Check read address generation
    check_read_addr();
    
    // Check visible region detection
    check_vidon();
    
    // Check LED status output
    check_led_status();
    
    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
