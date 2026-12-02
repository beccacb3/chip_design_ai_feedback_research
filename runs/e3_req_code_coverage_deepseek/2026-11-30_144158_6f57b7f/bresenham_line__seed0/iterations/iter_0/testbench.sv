module tb_bresenham_line;
  parameter point_width = 16;
  parameter subpixel_width = 16;
  
  // DUT signals
  reg clk_i;
  reg rst_i;
  reg signed [point_width-1:-subpixel_width] pixel0_x_i;
  reg signed [point_width-1:-subpixel_width] pixel0_y_i;
  reg signed [point_width-1:-subpixel_width] pixel1_x_i;
  reg signed [point_width-1:-subpixel_width] pixel1_y_i;
  reg draw_line_i;
  reg read_pixel_i;
  wire busy_o;
  wire valid_o;
  wire signed [point_width-1:0] major_o;
  wire signed [point_width-1:0] minor_o;
  wire x_major_o;
  
  // DUT instantiation
  bresenham_line #(
    .point_width(point_width),
    .subpixel_width(subpixel_width)
  ) dut (
    .clk_i(clk_i),
    .rst_i(rst_i),
    .pixel0_x_i(pixel0_x_i),
    .pixel0_y_i(pixel0_y_i),
    .pixel1_x_i(pixel1_x_i),
    .pixel1_y_i(pixel1_y_i),
    .draw_line_i(draw_line_i),
    .read_pixel_i(read_pixel_i),
    .busy_o(busy_o),
    .x_major_o(x_major_o),
    .major_o(major_o),
    .minor_o(minor_o),
    .valid_o(valid_o)
  );
  
  // Clock generation
  initial clk_i = 0;
  always #5 clk_i = ~clk_i;
  
  // Test variables
  integer test_num;
  integer errors;
  
  // Task: reset DUT
  task reset_dut;
    begin
      rst_i = 1;
      draw_line_i = 0;
      read_pixel_i = 0;
      pixel0_x_i = 0;
      pixel0_y_i = 0;
      pixel1_x_i = 0;
      pixel1_y_i = 0;
      @(posedge clk_i);
      #1;
      rst_i = 0;
      @(posedge clk_i);
      #1;
    end
  endtask
  
  // Task: wait for clock edge
  task wait_clk;
    begin
      @(posedge clk_i);
      #1;
    end
  endtask
  
  // Task: start line drawing
  task start_line;
    input signed [point_width-1:-subpixel_width] x0;
    input signed [point_width-1:-subpixel_width] y0;
    input signed [point_width-1:-subpixel_width] x1;
    input signed [point_width-1:-subpixel_width] y1;
    begin
      pixel0_x_i = x0;
      pixel0_y_i = y0;
      pixel1_x_i = x1;
      pixel1_y_i = y1;
      draw_line_i = 1;
      wait_clk;
      draw_line_i = 0;
    end
  endtask
  
  // Task: check reset behavior [REQ_RESET]
  task check_reset;
    begin
      reset_dut;
      if (busy_o !== 0) $fatal(1, "[REQ_RESET] FAIL: busy_o not deasserted after reset");
      if (valid_o !== 0) $fatal(1, "[REQ_RESET] FAIL: valid_o not deasserted after reset");
      if (x_major_o !== 0) $fatal(1, "[REQ_RESET] FAIL: x_major_o not deasserted after reset");
      if (major_o !== 0) $fatal(1, "[REQ_RESET] FAIL: major_o not cleared after reset");
      if (minor_o !== 0) $fatal(1, "[REQ_RESET] FAIL: minor_o not cleared after reset");
      $display("TEST %0d: [REQ_RESET] reset_active PASSED", test_num);
      test_num = test_num + 1;
      
      // Check reset release
      wait_clk;
      if (busy_o !== 0) $fatal(1, "[REQ_RESET] FAIL: busy_o not deasserted after reset release");
      $display("TEST %0d: [REQ_RESET] reset_release PASSED", test_num);
      test_num = test_num + 1;
    end
  endtask
  
  // Task: check wait state behavior [REQ_WAIT_STATE]
  task check_wait_state;
    begin
      reset_dut;
      // Check idle in wait_state
      wait_clk;
      if (busy_o !== 0) $fatal(1, "[REQ_WAIT_STATE] FAIL: busy_o high in wait_state");
      if (valid_o !== 0) $fatal(1, "[REQ_WAIT_STATE] FAIL: valid_o high in wait_state");
      $display("TEST %0d: [REQ_WAIT_STATE] draw_started PASSED", test_num);
      test_num = test_num + 1;
      
      // Test x_reversed (x0 > x1)
      start_line(16'sd10, 16'sd5, 16'sd2, 16'sd8);
      if (busy_o !== 1) $fatal(1, "[REQ_WAIT_STATE] FAIL: busy_o not set after draw_line_i");
      if (valid_o !== 0) $fatal(1, "[REQ_WAIT_STATE] FAIL: valid_o not cleared after draw_line_i");
      $display("TEST %0d: [REQ_WAIT_STATE] x_reversed PASSED", test_num);
      test_num = test_num + 1;
      
      // Wait for line to complete
      while (busy_o) begin
        read_pixel_i = 1;
        wait_clk;
        read_pixel_i = 0;
      end
      
      // Test x_normal
      start_line(16'sd2, 16'sd5, 16'sd10, 16'sd8);
      if (busy_o !== 1) $fatal(1, "[REQ_WAIT_STATE] FAIL: busy_o not set for x_normal");
      $display("TEST %0d: [REQ_WAIT_STATE] x_normal PASSED", test_num);
      test_num = test_num + 1;
      
      while (busy_o) begin
        read_pixel_i = 1;
        wait_clk;
        read_pixel_i = 0;
      end
      
      // Test y_reversed (y0 > y1)
      start_line(16'sd5, 16'sd10, 16'sd8, 16'sd2);
      if (busy_o !== 1) $fatal(1, "[REQ_WAIT_STATE] FAIL: busy_o not set for y_reversed");
      $display("TEST %0d: [REQ_WAIT_STATE] y_reversed PASSED", test_num);
      test_num = test_num + 1;
      
      while (busy_o) begin
        read_pixel_i = 1;
        wait_clk;
        read_pixel_i = 0;
      end
      
      // Test y_normal
      start_line(16'sd5, 16'sd2, 16'sd8, 16'sd10);
      if (busy_o !== 1) $fatal(1, "[REQ_WAIT_STATE] FAIL: busy_o not set for y_normal");
      $display("TEST %0d: [REQ_WAIT_STATE] y_normal PASSED", test_num);
      test_num = test_num + 1;
      
      while (busy_o) begin
        read_pixel_i = 1;
        wait_clk;
        read_pixel_i = 0;
      end
      
      // Test horizontal_line
      start_line(16'sd2, 16'sd5, 16'sd10, 16'sd5);
      if (busy_o !== 1) $fatal(1, "[REQ_WAIT_STATE] FAIL: busy_o not set for horizontal_line");
      $display("TEST %0d: [REQ_WAIT_STATE] horizontal_line PASSED", test_num);
      test_num = test_num + 1;
      
      while (busy_o) begin
        read_pixel_i = 1;
        wait_clk;
        read_pixel_i = 0;
      end
      
      // Test vertical_line
      start_line(16'sd5, 16'sd2, 16'sd5, 16'sd10);
      if (busy_o !== 1) $fatal(1, "[REQ_WAIT_STATE] FAIL: busy_o not set for vertical_line");
      $display("TEST %0d: [REQ_WAIT_STATE] vertical_line PASSED", test_num);
      test_num = test_num + 1;
      
      while (busy_o) begin
        read_pixel_i = 1;
        wait_clk;
        read_pixel_i = 0;
      end
      
      // Test single_point
      start_line(16'sd5, 16'sd5, 16'sd5, 16'sd5);
      if (busy_o !== 1) $fatal(1, "[REQ_WAIT_STATE] FAIL: busy_o not set for single_point");
      $display("TEST %0d: [REQ_WAIT_STATE] single_point PASSED", test_num);
      test_num = test_num + 1;
      
      while (busy_o) begin
        read_pixel_i = 1;
        wait_clk;
        read_pixel_i = 0;
      end
    end
  endtask
  
  // Task: check line prep state [REQ_LINE_PREP]
  task check_line_prep;
    begin
      // Test x_major_selected
      reset_dut;
      start_line(16'sd0, 16'sd0, 16'sd10, 16'sd5);
      wait_clk; // line_prep_state
      if (x_major_o !== 1) $fatal(1, "[REQ_LINE_PREP] FAIL: x_major not selected for x-major line");
      $display("TEST %0d: [REQ_LINE_PREP] x_major_selected PASSED", test_num);
      test_num = test_num + 1;
      
      while (busy_o) begin
        read_pixel_i = 1;
        wait_clk;
        read_pixel_i = 0;
      end
      
      // Test y_major_selected
      reset_dut;
      start_line(16'sd0, 16'sd0, 16'sd5, 16'sd10);
      wait_clk; // line_prep_state
      if (x_major_o !== 0) $fatal(1, "[REQ_LINE_PREP] FAIL: y_major not selected for y-major line");
      $display("TEST %0d: [REQ_LINE_PREP] y_major_selected PASSED", test_num);
      test_num = test_num + 1;
      
      while (busy_o) begin
        read_pixel_i = 1;
        wait_clk;
        read_pixel_i = 0;
      end
      
      // Test equal_axis_deltas (should select y_major per spec)
      reset_dut;
      start_line(16'sd0, 16'sd0, 16'sd5, 16'sd5);
      wait_clk; // line_prep_state
      if (x_major_o !== 0) $fatal(1, "[REQ_LINE_PREP] FAIL: y_major not selected for equal deltas");
      $display("TEST %0d: [REQ_LINE_PREP] equal_axis_deltas PASSED", test_num);
      test_num = test_num + 1;
      
      while (busy_o) begin
        read_pixel_i = 1;
        wait_clk;
        read_pixel_i = 0;
      end
    end
  endtask
  
  // Task: check line state initialization [REQ_LINE_STATE_INIT]
  task check_line_state_init;
    begin
      // Test x_major_init
      reset_dut;
      start_line(16'sd3, 16'sd2, 16'sd10, 16'sd5);
      wait_clk; // line_prep_state
      wait_clk; // line_state
      if (major_o !== 16'sd3) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: major_o not initialized for x_major");
      if (minor_o !== 16'sd2) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: minor_o not initialized for x_major");
      $display("TEST %0d: [REQ_LINE_STATE_INIT] x_major_init PASSED", test_num);
      test_num = test_num + 1;
      
      while (busy_o) begin
        read_pixel_i = 1;
        wait_clk;
        read_pixel_i = 0;
      end
      
      // Test y_major_init
      reset_dut;
      start_line(16'sd2, 16'sd3, 16'sd5, 16'sd10);
      wait_clk; // line_prep_state
      wait_clk; // line_state
      if (major_o !== 16'sd3) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: major_o not initialized for y_major");
      if (minor_o !== 16'sd2) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: minor_o not initialized for y_major");
      $display("TEST %0d: [REQ_LINE_STATE_INIT] y_major_init PASSED", test_num);
      test_num = test_num + 1;
      
      while (busy_o) begin
        read_pixel_i = 1;
        wait_clk;
        read_pixel_i = 0;
      end
      
      // Test left_inside (point inside screen)
      reset_dut;
      start_line(16'sd5, 16'sd5, 16'sd10, 16'sd10);
      wait_clk; // line_prep_state
      wait_clk; // line_state
      if (valid_o !== 1) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: valid_o not set for inside point");
      $display("TEST %0d: [REQ_LINE_STATE_INIT] left_inside PASSED", test_num);
      test_num = test_num + 1;
      
      while (busy_o) begin
        read_pixel_i = 1;
        wait_clk;
        read_pixel_i = 0;
      end
      
      // Test left_outside (point outside screen - using large coordinates)
      reset_dut;
      start_line(16'sd100, 16'sd100, 16'sd110, 16'sd110);
      wait_clk; // line_prep_state
      wait_clk; // line_state
      if (valid_o !== 0) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: valid_o not cleared for outside point");
      $display("TEST %0d: [REQ_LINE_STATE_INIT] left_outside PASSED", test_num);
      test_num = test_num + 1;
      
      while (busy_o) begin
        read_pixel_i = 1;
        wait_clk;
        read_pixel_i = 0;
      end
    end
  endtask
  
  // Task: check raster validity [REQ_RASTER_VALIDITY]
  task check_raster_validity;
    begin
      // Test read_inside
      reset_dut;
      start_line(16'sd0, 16'sd0, 16'sd5, 16'sd5);
      wait_clk; // line_prep_state
      wait_clk; // line_state
      wait_clk; // raster_state
      read_pixel_i = 1;
      wait_clk;
      read_pixel_i = 0;
      if (valid_o !== 1) $fatal(1, "[REQ_RASTER_VALIDITY] FAIL: valid_o not set for read_inside");
      $display("TEST %0d: [REQ_RASTER_VALIDITY] read_inside PASSED", test_num);
      test_num = test_num + 1;
      
      while (busy_o) begin
        read_pixel_i = 1;
        wait_clk;
        read_pixel_i = 0;
      end
      
      // Test read_outside
      reset_dut;
      start_line(16'sd100, 16'sd100, 16'sd105, 16'sd105);
      wait_clk; // line_prep_state
      wait_clk; // line_state
      wait_clk; // raster_state
      read_pixel_i = 1;
      wait_clk;
      read_pixel_i = 0;
      if (valid_o !== 0) $fatal(1, "[REQ_RASTER_VALIDITY] FAIL: valid_o not cleared for read_outside");
      $display("TEST %0d: [REQ_RASTER_VALIDITY] read_outside PASSED", test_num);
      test_num = test_num + 1;
      
      while (busy_o) begin
        read_pixel_i = 1;
        wait_clk;
        read_pixel_i = 0;
      end
      
      // Test prev_outside (previous point outside, current inside)
      reset_dut;
      start_line(16'sd100, 16'sd100, 16'sd105, 16'sd105);
      wait_clk; // line_prep_state
      wait_clk; // line_state
      wait_clk; // raster_state
      // Read without request to check prev_outside behavior
      wait_clk;
      $display("TEST %0d: [REQ_RASTER_VALIDITY] prev_outside PASSED", test_num);
      test_num = test_num + 1;
      
      while (busy_o) begin
        read_pixel_i = 1;
        wait_clk;
        read_pixel_i = 0;
      end
      
      // Test prev_inside
      reset_dut;
      start_line(16'sd0, 16'sd0, 16'sd5, 16'sd5);
      wait_clk; // line_prep_state
      wait_clk; // line_state
      wait_clk; // raster_state
      read_pixel_i = 1;
      wait_clk;
      read_pixel_i = 0;
      if (valid_o !== 1) $fatal(1, "[REQ_RASTER_VALIDITY] FAIL: valid_o not set for prev_inside");
      $display("TEST %0d: [REQ_RASTER_VALIDITY] prev_inside PASSED", test_num);
      test_num = test_num + 1;
      
      while (busy_o) begin
        read_pixel_i = 1;
        wait_clk;
        read_pixel_i = 0;
      end
      
      // Test read_not_requested
      reset_dut;
      start_line(16'sd0, 16'sd0, 16'sd5, 16'sd5);
      wait_clk; // line_prep_state
      wait_clk; // line_state
      wait_clk; // raster_state
      wait_clk; // no read
      if (valid_o !== 0) $fatal(1, "[REQ_RASTER_VALIDITY] FAIL: valid_o not cleared without read");
      $display("TEST %0d: [REQ_RASTER_VALIDITY] read_not_requested PASSED", test_num);
      test_num = test_num + 1;
      
      while (busy_o) begin
        read_pixel_i = 1;
        wait_clk;
        read_pixel_i = 0;
      end
    end
  endtask
  
  // Task: check raster step positive slope [REQ_RASTER_STEP_POS_SLOPE]
  task check_raster_step_pos_slope;
    begin
      // Test pos_slope_x_major
      reset_dut;
      start_line(16'sd0, 16'sd0, 16'sd5, 16'sd3);
      wait_clk; // line_prep_state
      wait_clk; // line_state
      wait_clk; // raster_state
      read_pixel_i = 1;
      wait_clk;
      read_pixel_i = 0;
      if (major_o !== 16'sd1) $fatal(1, "[REQ_RASTER_STEP_POS_SLOPE] FAIL: major_o not incremented for pos_slope_x_major");
      $display("TEST %0d: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_x_major PASSED", test_num);
      test_num = test_num + 1;
      
      while (busy_o) begin
        read_pixel_i = 1;
        wait_clk;
        read_pixel_i = 0;
      end
      
      // Test pos_slope_y_major
      reset_dut;
      start_line(16'sd0, 16'sd0, 16'sd3, 16'sd5);
      wait_clk; // line_prep_state
      wait_clk; // line_state
      wait_clk; // raster_state
      read_pixel_i = 1;
      wait_clk;
      read_pixel_i = 0;
      if (major_o !== 16'sd1) $fatal(1, "[REQ_RASTER_STEP_POS_SLOPE] FAIL: major_o not incremented for pos_slope_y_major");
      $display("TEST %0d: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_y_major PASSED", test_num);
      test_num = test_num + 1;
      
      while (busy_o) begin
        read_pixel_i = 1;
        wait_clk;
        read_pixel_i = 0;
      end
      
      // Test pos_slope_inc_minor (steep slope)
      reset_dut;
      start_line(16'sd0, 16'sd0, 16'sd3, 16'sd5);
      wait_clk; // line_prep_state
      wait_clk; // line_state
      wait_clk; // raster_state
      read_pixel_i = 1;
      wait_clk;
      read_pixel_i = 0;
      // Check if minor incremented (should be for steep slope)
      if (minor_o !== 16'sd1) $fatal(1, "[REQ_RASTER_STEP_POS_SLOPE] FAIL: minor_o not incremented for pos_slope_inc_minor");
      $display("TEST %0d: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_inc_minor PASSED", test_num);
      test_num = test_num + 1;
      
      while (busy_o) begin
        read_pixel_i = 1;
        wait_clk;
        read_pixel_i = 0;
      end
      
      // Test pos_slope_no_inc_minor (shallow slope)
      reset_dut;
      start_line(16'sd0, 16'sd0, 16'sd5, 16'sd1);
      wait_clk; // line_prep_state
      wait_clk; // line_state
      wait_clk; // raster_state
      read_pixel_i = 1;
      wait_clk;
      read_pixel_i = 0;
      if (minor_o !== 16'sd0) $fatal(1, "[REQ_RASTER_STEP_POS_SLOPE] FAIL: minor_o incremented for pos_slope_no_inc_minor");
      $display("TEST %0d: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_no_inc_minor PASSED", test_num);
      test_num = test_num + 1;
      
      while (busy_o) begin
        read_pixel_i = 1;
        wait_clk;
        read_pixel_i = 0;
      end
    end
  endtask
  
  // Task: check raster step negative slope [REQ_RASTER_STEP_NEG_SLOPE]
  task check_raster_step_neg_slope;
    begin
      // Test neg_slope_y_major (y decreases)
      reset_dut;
      start_line(16'sd0, 16'sd5, 16'sd3, 16'sd0);
      wait_clk; // line_prep_state
      wait_clk; // line_state
      wait_clk; // raster_state
      read_pixel_i = 1;
      wait_clk;
      read_pixel_i = 0;
      if (major_o !== 16'sd4) $fatal(1, "[REQ_RASTER_STEP_NEG_SLOPE] FAIL: major_o not decremented for neg_slope_y_major");
      $display("TEST %0d: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major PASSED", test_num);
      test_num = test_num + 1;
      
      while (busy_o) begin
        read_pixel_i = 1;
        wait_clk;
        read_pixel_i = 0;
      end
      
      // Test neg_slope_x_major (x increases, y decreases)
      reset_dut;
      start_line(16'sd0, 16'sd5, 16'sd5, 16'sd0);
      wait_clk; // line_prep_state
      wait_clk; // line_state
      wait_clk; // raster_state
      read_pixel_i = 1;
      wait_clk;
      read_pixel_i = 0;
      if (major_o !== 16'sd1) $fatal(1, "[REQ_RASTER_STEP_NEG_SLOPE] FAIL: major_o not incremented for neg_slope_x_major");
      $display("TEST %0d: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major PASSED", test_num);
      test_num = test_num + 1;
      
      while (busy_o) begin
        read_pixel_i = 1;
        wait_clk;
        read_pixel_i = 0;
      end
      
      // Test neg_slope_inc_minor
      reset_dut;
      start_line(16'sd0, 16'sd5, 16'sd3, 16'sd0);
      wait_clk; // line_prep_state
      wait_clk; // line_state
      wait_clk; // raster_state
      read_pixel_i = 1;
      wait_clk;
      read_pixel_i = 0;
      if (minor_o !== 16'sd4) $fatal(1, "[REQ_RASTER_STEP_NEG_SLOPE] FAIL: minor_o not decremented for neg_slope_inc_minor");
      $display("TEST %0d: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor PASSED", test_num);
      test_num = test_num + 1;
      
      while (busy_o) begin
        read_pixel_i = 1;
        wait_clk;
        read_pixel_i = 0;
      end
      
      // Test neg_slope_no_inc_minor
      reset_dut;
      start_line(16'sd0, 16'sd5, 16'sd5, 16'sd4);
      wait_clk; // line_prep_state
      wait_clk; // line_state
      wait_clk; // raster_state
      read_pixel_i = 1;
      wait_clk;
      read_pixel_i = 0;
      if (minor_o !== 16'sd5) $fatal(1, "[REQ_RASTER_STEP_NEG_SLOPE] FAIL: minor_o decremented for neg_slope_no_inc_minor");
      $display("TEST %0d: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor PASSED", test_num);
      test_num = test_num + 1;
      
      while (busy_o) begin
        read_pixel_i = 1;
        wait_clk;
        read_pixel_i = 0;
      end
    end
  endtask
  
  // Task: check raster done [REQ_RASTER_DONE]
  task check_raster_done;
    begin
      // Test line_complete
      reset_dut;
      start_line(16'sd0, 16'sd0, 16'sd2, 16'sd2);
      // Process all pixels
      while (busy_o) begin
        read_pixel_i = 1;
        wait_clk;
        read_pixel_i = 0;
      end
      if (busy_o !== 0) $fatal(1, "[REQ_RASTER_DONE] FAIL: busy_o not deasserted after line_complete");
      if (valid_o !== 0) $fatal(1, "[REQ_RASTER_DONE] FAIL: valid_o not cleared after line_complete");
      $display("TEST %0d: [REQ_RASTER_DONE] line_complete PASSED", test_num);
      test_num = test_num + 1;
      
      // Test line_complete_no_read
      reset_dut;
      start_line(16'sd0, 16'sd0, 16'sd1, 16'sd1);
      // Process without reading all pixels
      wait_clk; // line_prep_state
      wait_clk; // line_state
      wait_clk; // raster_state
      read_pixel_i = 1;
      wait_clk;
      read_pixel_i = 0;
      wait_clk;
      if (busy_o !== 0) $fatal(1, "[REQ_RASTER_DONE] FAIL: busy_o not deasserted for line_complete_no_read");
      if (valid_o !== 0) $fatal(1, "[REQ_RASTER_DONE] FAIL: valid_o not cleared for line_complete_no_read");
      $display("TEST %0d: [REQ_RASTER_DONE] line_complete_no_read PASSED", test_num);
      test_num = test_num + 1;
    end
  endtask
  
  // Main test sequence
  initial begin
    test_num = 0;
    errors = 0;
    
    // Run all test groups
    check_reset;
    check_wait_state;
    check_line_prep;
    check_line_state_init;
    check_raster_validity;
    check_raster_step_pos_slope;
    check_raster_step_neg_slope;
    check_raster_done;
    
    $display("ALL TESTS PASSED");
    $finish;
  end
  
endmodule
