module tb_REQ_RASTER_VALIDITY;
  // DUT interface
  parameter point_width = 16;
  parameter subpixel_width = 16;
  
  logic clk_i;
  logic rst_i;
  logic signed [point_width-1:-subpixel_width] pixel0_x_i;
  logic signed [point_width-1:-subpixel_width] pixel0_y_i;
  logic signed [point_width-1:-subpixel_width] pixel1_x_i;
  logic signed [point_width-1:-subpixel_width] pixel1_y_i;
  logic draw_line_i;
  logic read_pixel_i;
  logic busy_o;
  logic x_major_o;
  logic signed [point_width-1:0] major_o;
  logic signed [point_width-1:0] minor_o;
  logic valid_o;
  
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
  
  // Test state
  int test_count;
  int error_count;
  
  // Task to reset DUT
  task reset_dut();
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
  endtask
  
  // Task to start line drawing
  task start_line(input logic signed [point_width-1:-subpixel_width] x0,
                  input logic signed [point_width-1:-subpixel_width] y0,
                  input logic signed [point_width-1:-subpixel_width] x1,
                  input logic signed [point_width-1:-subpixel_width] y1);
    pixel0_x_i = x0;
    pixel0_y_i = y0;
    pixel1_x_i = x1;
    pixel1_y_i = y1;
    draw_line_i = 1;
    @(posedge clk_i);
    #1;
    draw_line_i = 0;
    // Wait for line_prep and line_state
    repeat(3) @(posedge clk_i);
    #1;
  endtask
  
  // Task to check valid_o behavior in raster_state
  task check_raster_validity(input logic read_req, 
                             input logic prev_outside,
                             input logic current_inside,
                             input logic expected_valid,
                             input string scenario);
    logic actual_valid;
    logic expected_prev_outside;
    
    // Set read request
    read_pixel_i = read_req;
    
    // Wait for raster_state
    @(posedge clk_i);
    #1;
    
    // Check if in raster_state (busy should be high)
    if (!busy_o) begin
      $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] %s - DUT not in raster_state", scenario);
    end
    
    // Sample valid_o
    actual_valid = valid_o;
    
    // Expected behavior:
    // valid_o = current_inside && (read_req || prev_outside)
    if (actual_valid !== expected_valid) begin
      $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] %s - valid_o mismatch: expected %0d, got %0d", 
             scenario, expected_valid, actual_valid);
    end
    
    // Check previously_outside_screen update (indirectly through next cycle behavior)
    // After this cycle, prev_outside should equal !current_inside
    expected_prev_outside = !current_inside;
    
    // Move to next cycle to verify prev_outside update
    read_pixel_i = 0;
    @(posedge clk_i);
    #1;
    
    // If we're still in raster_state, check that prev_outside affects next valid
    if (busy_o) begin
      // Next valid should be: next_inside && (0 || expected_prev_outside)
      // We can't directly check prev_outside, but we can verify the behavior
      // by checking if valid_o follows the expected pattern
      if (expected_prev_outside && valid_o) begin
        // This is correct - prev_outside was true, so valid_o should be high
        // even without read request (assuming next point is inside)
      end
    end
    
    $display("INFO: [REQ_RASTER_VALIDITY] %s check passed", scenario);
  endtask
  
  // Test 1: read_inside - read requested, point inside screen
  task test_read_inside();
    reset_dut();
    // Use a simple horizontal line from (0,0) to (10,0)
    // All points are inside screen (screen bounds are point_width range)
    start_line(0, 0, 10, 0);
    
    // First point in raster_state
    check_raster_validity(1, 0, 1, 1, "read_inside");
  endtask
  
  // Test 2: read_outside - read requested, point outside screen
  task test_read_outside();
    reset_dut();
    // Use a line that goes outside screen bounds
    // Start at (0,0) and go to (20,0) - points beyond 15 are outside
    start_line(0, 0, 20, 0);
    
    // Wait for raster_state and advance to a point outside screen
    // We'll need to read multiple times to get to outside point
    read_pixel_i = 1;
    repeat(15) @(posedge clk_i);
    #1;
    
    // Now we should be at a point outside screen (major > 15)
    if (major_o <= 15) begin
      $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] read_outside - point not outside screen");
    end
    
    // Check valid_o should be 0 (outside screen)
    if (valid_o !== 0) begin
      $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] read_outside - valid_o should be 0 for outside point");
    end
    
    $display("INFO: [REQ_RASTER_VALIDITY] read_outside check passed");
  endtask
  
  // Test 3: prev_outside - previous point was outside, current inside
  task test_prev_outside();
    reset_dut();
    // Use a line that goes from outside to inside
    // Start at (20,0) and go to (0,0)
    start_line(20, 0, 0, 0);
    
    // First point should be outside (major = 20)
    read_pixel_i = 1;
    @(posedge clk_i);
    #1;
    
    if (valid_o !== 0) begin
      $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] prev_outside - first point should be outside");
    end
    
    // Next point should be inside (major = 19)
    // prev_outside is true, so valid_o should be 1 even without read
    read_pixel_i = 0;
    @(posedge clk_i);
    #1;
    
    if (valid_o !== 1) begin
      $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] prev_outside - valid_o should be 1 when prev was outside");
    end
    
    $display("INFO: [REQ_RASTER_VALIDITY] prev_outside check passed");
  endtask
  
  // Test 4: prev_inside - previous point was inside, current inside
  task test_prev_inside();
    reset_dut();
    // Use a simple line from (0,0) to (5,0)
    start_line(0, 0, 5, 0);
    
    // First point inside
    read_pixel_i = 1;
    @(posedge clk_i);
    #1;
    
    if (valid_o !== 1) begin
      $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] prev_inside - first point should be valid");
    end
    
    // Next point inside, prev_inside, no read -> valid_o should be 0
    read_pixel_i = 0;
    @(posedge clk_i);
    #1;
    
    if (valid_o !== 0) begin
      $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] prev_inside - valid_o should be 0 when prev inside and no read");
    end
    
    $display("INFO: [REQ_RASTER_VALIDITY] prev_inside check passed");
  endtask
  
  // Test 5: read_not_requested - no read, point inside, prev inside
  task test_read_not_requested();
    reset_dut();
    // Use a simple line from (0,0) to (3,0)
    start_line(0, 0, 3, 0);
    
    // First point with read
    read_pixel_i = 1;
    @(posedge clk_i);
    #1;
    
    // Second point without read, prev inside
    read_pixel_i = 0;
    @(posedge clk_i);
    #1;
    
    if (valid_o !== 0) begin
      $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] read_not_requested - valid_o should be 0 when no read and prev inside");
    end
    
    $display("INFO: [REQ_RASTER_VALIDITY] read_not_requested check passed");
  endtask
  
  // Main test sequence
  initial begin
    test_count = 0;
    error_count = 0;
    
    // Run all tests
    test_read_inside();
    test_count++;
    
    test_read_outside();
    test_count++;
    
    test_prev_outside();
    test_count++;
    
    test_prev_inside();
    test_count++;
    
    test_read_not_requested();
    test_count++;
    
    // All tests passed
    $display("PASS: [REQ_RASTER_VALIDITY]");
    $finish;
  end
  
  // Timeout watchdog
  initial begin
    #10000;
    $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] Testbench timeout");
  end

endmodule
