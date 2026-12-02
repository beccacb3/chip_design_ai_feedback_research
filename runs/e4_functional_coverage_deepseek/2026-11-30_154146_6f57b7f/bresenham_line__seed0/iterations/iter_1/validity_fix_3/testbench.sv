module tb_bresenham_line;
  // Parameters matching DUT
  parameter point_width = 16;
  parameter subpixel_width = 16;
  parameter int WIDTH = point_width + subpixel_width;
  
  // DUT signals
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
  
  // Testbench signals
  int test_count = 0;
  logic signed [point_width-1:0] expected_major, expected_minor;
  logic expected_valid, expected_busy, expected_x_major;
  
  // Clock generation
  initial begin
    clk_i = 0;
    forever #5 clk_i = ~clk_i;
  end
  
  // Task to apply reset
  task apply_reset();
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
  
  // Task to start a line draw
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
  endtask
  
  // Task to wait for busy to deassert with read pulses
  task wait_not_busy();
    while (busy_o) begin
      read_pixel_i = 1;
      @(posedge clk_i);
      #1;
      read_pixel_i = 0;
    end
  endtask
  
  // Task to read a pixel
  task read_pixel();
    read_pixel_i = 1;
    @(posedge clk_i);
    #1;
    read_pixel_i = 0;
  endtask
  
  // Task to wait for line_prep_state and sample x_major_o
  task wait_for_line_prep(output logic sampled_x_major);
    // After start_line, we are in line_prep_state
    // Sample x_major_o at this point
    sampled_x_major = x_major_o;
    // Wait for line_state
    @(posedge clk_i);
    #1;
    // Wait for raster_state
    @(posedge clk_i);
    #1;
  endtask
  
  // Helper function to get integer part of fixed point
  function automatic logic signed [point_width-1:0] get_int_part(
    input logic signed [point_width-1:-subpixel_width] val
  );
    logic signed [point_width-1:0] result;
    result = val[point_width-1:-subpixel_width] >>> subpixel_width;
    get_int_part = result;
  endfunction
  
  // Test 1: Reset behavior [REQ_RESET]
  task test_reset();
    $display("Testing reset behavior [REQ_RESET]");
    apply_reset();
    
    // Check reset values
    if (busy_o !== 0) $fatal(1, "FAIL [REQ_RESET]: busy_o not deasserted after reset");
    if (valid_o !== 0) $fatal(1, "FAIL [REQ_RESET]: valid_o not deasserted after reset");
    if (x_major_o !== 0) $fatal(1, "FAIL [REQ_RESET]: x_major_o not deasserted after reset");
    if (major_o !== 0) $fatal(1, "FAIL [REQ_RESET]: major_o not zero after reset");
    if (minor_o !== 0) $fatal(1, "FAIL [REQ_RESET]: minor_o not zero after reset");
    
    // Test reset while busy
    start_line(0, 0, 10, 5);
    #1;
    rst_i = 1;
    @(posedge clk_i);
    #1;
    if (busy_o !== 0) $fatal(1, "FAIL [REQ_RESET]: busy_o not deasserted during active reset");
    if (valid_o !== 0) $fatal(1, "FAIL [REQ_RESET]: valid_o not deasserted during active reset");
    rst_i = 0;
    @(posedge clk_i);
    #1;
    
    $display("  Reset tests passed");
  endtask
  
  // Test 2: Wait state and line preparation [REQ_WAIT_STATE]
  task test_wait_state();
    logic signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
    
    $display("Testing wait state and line preparation [REQ_WAIT_STATE]");
    apply_reset();
    
    // Test idle in wait state
    #10;
    if (busy_o !== 0) $fatal(1, "FAIL [REQ_WAIT_STATE]: busy_o high in wait state");
    
    // Test horizontal line (x-major)
    x0 = 2.5; y0 = 3.0; x1 = 10.5; y1 = 3.0;
    start_line(x0, y0, x1, y1);
    #1;
    if (busy_o !== 1) $fatal(1, "FAIL [REQ_WAIT_STATE]: busy_o not set after draw_line");
    if (valid_o !== 0) $fatal(1, "FAIL [REQ_WAIT_STATE]: valid_o not cleared after draw_line");
    
    // Wait for line to complete with read pulses
    wait_not_busy();
    
    // Test reversed x line
    x0 = 10.5; y0 = 3.0; x1 = 2.5; y1 = 3.0;
    start_line(x0, y0, x1, y1);
    wait_not_busy();
    
    // Test vertical line (y-major)
    x0 = 3.0; y0 = 2.5; x1 = 3.0; y1 = 10.5;
    start_line(x0, y0, x1, y1);
    wait_not_busy();
    
    // Test reversed y line
    x0 = 3.0; y0 = 10.5; x1 = 3.0; y1 = 2.5;
    start_line(x0, y0, x1, y1);
    wait_not_busy();
    
    // Test single point
    x0 = 5.0; y0 = 5.0; x1 = 5.0; y1 = 5.0;
    start_line(x0, y0, x1, y1);
    wait_not_busy();
    
    $display("  Wait state tests passed");
  endtask
  
  // Test 3: Line preparation and major axis selection [REQ_LINE_PREP]
  task test_line_prep();
    logic signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
    logic sampled_x_major;
    
    $display("Testing line preparation [REQ_LINE_PREP]");
    apply_reset();
    
    // Test x-major selection
    x0 = 0.0; y0 = 0.0; x1 = 10.0; y1 = 5.0;
    start_line(x0, y0, x1, y1);
    wait_for_line_prep(sampled_x_major);
    if (sampled_x_major !== 1) $fatal(1, "FAIL [REQ_LINE_PREP]: x_major_o not set for x-major line");
    wait_not_busy();
    
    // Test y-major selection
    x0 = 0.0; y0 = 0.0; x1 = 5.0; y1 = 10.0;
    start_line(x0, y0, x1, y1);
    wait_for_line_prep(sampled_x_major);
    if (sampled_x_major !== 0) $fatal(1, "FAIL [REQ_LINE_PREP]: x_major_o not cleared for y-major line");
    wait_not_busy();
    
    // Test equal axis deltas (should be y-major per spec)
    x0 = 0.0; y0 = 0.0; x1 = 5.0; y1 = 5.0;
    start_line(x0, y0, x1, y1);
    wait_for_line_prep(sampled_x_major);
    if (sampled_x_major !== 0) $fatal(1, "FAIL [REQ_LINE_PREP]: x_major_o not cleared for equal deltas");
    wait_not_busy();
    
    $display("  Line prep tests passed");
  endtask
  
  // Test 4: Line state initialization [REQ_LINE_STATE_INIT]
  task test_line_state_init();
    logic signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
    logic signed [point_width-1:0] exp_major, exp_minor;
    logic sampled_x_major;
    
    $display("Testing line state initialization [REQ_LINE_STATE_INIT]");
    apply_reset();
    
    // Test x-major initialization
    x0 = 2.5; y0 = 3.5; x1 = 10.5; y1 = 7.5;
    start_line(x0, y0, x1, y1);
    wait_for_line_prep(sampled_x_major);
    // Check initial output in line_state
    exp_major = get_int_part(x0);
    exp_minor = get_int_part(y0);
    if (major_o !== exp_major) $fatal(1, "FAIL [REQ_LINE_STATE_INIT]: major_o incorrect for x-major init");
    if (minor_o !== exp_minor) $fatal(1, "FAIL [REQ_LINE_STATE_INIT]: minor_o incorrect for x-major init");
    wait_not_busy();
    
    // Test y-major initialization
    x0 = 3.5; y0 = 2.5; x1 = 7.5; y1 = 10.5;
    start_line(x0, y0, x1, y1);
    wait_for_line_prep(sampled_x_major);
    exp_major = get_int_part(y0);
    exp_minor = get_int_part(x0);
    if (major_o !== exp_major) $fatal(1, "FAIL [REQ_LINE_STATE_INIT]: major_o incorrect for y-major init");
    if (minor_o !== exp_minor) $fatal(1, "FAIL [REQ_LINE_STATE_INIT]: minor_o incorrect for y-major init");
    wait_not_busy();
    
    $display("  Line state init tests passed");
  endtask
  
  // Test 5: Raster validity [REQ_RASTER_VALIDITY]
  task test_raster_validity();
    logic signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
    
    $display("Testing raster validity [REQ_RASTER_VALIDITY]");
    apply_reset();
    
    // Test with read requested
    x0 = 0.0; y0 = 0.0; x1 = 5.0; y1 = 0.0;
    start_line(x0, y0, x1, y1);
    #1;
    read_pixel();
    if (valid_o !== 1) $fatal(1, "FAIL [REQ_RASTER_VALIDITY]: valid_o not set after read");
    wait_not_busy();
    
    // Test without read
    x0 = 0.0; y0 = 0.0; x1 = 5.0; y1 = 0.0;
    start_line(x0, y0, x1, y1);
    #1;
    @(posedge clk_i);
    #1;
    // valid_o should be 0 if no read and previous was inside
    if (valid_o !== 0) $fatal(1, "FAIL [REQ_RASTER_VALIDITY]: valid_o set without read");
    wait_not_busy();
    
    $display("  Raster validity tests passed");
  endtask
  
  // Test 6: Positive slope rasterization [REQ_RASTER_STEP_POS_SLOPE]
  task test_pos_slope();
    logic signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
    logic signed [point_width-1:0] exp_major, exp_minor;
    int steps;
    
    $display("Testing positive slope rasterization [REQ_RASTER_STEP_POS_SLOPE]");
    apply_reset();
    
    // Test x-major positive slope
    x0 = 0.0; y0 = 0.0; x1 = 10.0; y1 = 5.0;
    start_line(x0, y0, x1, y1);
    #1;
    
    // Read all pixels and verify
    steps = 0;
    while (busy_o) begin
      read_pixel();
      if (valid_o) begin
        // Expected values for Bresenham line from (0,0) to (10,5)
        case (steps)
          0: begin exp_major = 0; exp_minor = 0; end
          1: begin exp_major = 1; exp_minor = 0; end
          2: begin exp_major = 2; exp_minor = 1; end
          3: begin exp_major = 3; exp_minor = 1; end
          4: begin exp_major = 4; exp_minor = 2; end
          5: begin exp_major = 5; exp_minor = 2; end
          6: begin exp_major = 6; exp_minor = 3; end
          7: begin exp_major = 7; exp_minor = 3; end
          8: begin exp_major = 8; exp_minor = 4; end
          9: begin exp_major = 9; exp_minor = 4; end
          10: begin exp_major = 10; exp_minor = 5; end
          default: $fatal(1, "FAIL [REQ_RASTER_STEP_POS_SLOPE]: too many steps");
        endcase
        if (major_o !== exp_major || minor_o !== exp_minor)
          $fatal(1, "FAIL [REQ_RASTER_STEP_POS_SLOPE]: pixel mismatch at step %0d", steps);
        steps++;
      end
    end
    if (steps != 11) $fatal(1, "FAIL [REQ_RASTER_STEP_POS_SLOPE]: expected 11 pixels, got %0d", steps);
    
    // Test y-major positive slope
    x0 = 0.0; y0 = 0.0; x1 = 5.0; y1 = 10.0;
    start_line(x0, y0, x1, y1);
    #1;
    
    steps = 0;
    while (busy_o) begin
      read_pixel();
      if (valid_o) begin
        case (steps)
          0: begin exp_major = 0; exp_minor = 0; end
          1: begin exp_major = 1; exp_minor = 0; end
          2: begin exp_major = 2; exp_minor = 1; end
          3: begin exp_major = 3; exp_minor = 1; end
          4: begin exp_major = 4; exp_minor = 2; end
          5: begin exp_major = 5; exp_minor = 2; end
          6: begin exp_major = 6; exp_minor = 3; end
          7: begin exp_major = 7; exp_minor = 3; end
          8: begin exp_major = 8; exp_minor = 4; end
          9: begin exp_major = 9; exp_minor = 4; end
          10: begin exp_major = 10; exp_minor = 5; end
          default: $fatal(1, "FAIL [REQ_RASTER_STEP_POS_SLOPE]: too many steps");
        endcase
        if (major_o !== exp_major || minor_o !== exp_minor)
          $fatal(1, "FAIL [REQ_RASTER_STEP_POS_SLOPE]: pixel mismatch at step %0d", steps);
        steps++;
      end
    end
    if (steps != 11) $fatal(1, "FAIL [REQ_RASTER_STEP_POS_SLOPE]: expected 11 pixels, got %0d", steps);
    
    $display("  Positive slope tests passed");
  endtask
  
  // Test 7: Negative slope rasterization [REQ_RASTER_STEP_NEG_SLOPE]
  task test_neg_slope();
    logic signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
    logic signed [point_width-1:0] exp_major, exp_minor;
    int steps;
    
    $display("Testing negative slope rasterization [REQ_RASTER_STEP_NEG_SLOPE]");
    apply_reset();
    
    // Test x-major negative slope
    x0 = 0.0; y0 = 5.0; x1 = 10.0; y1 = 0.0;
    start_line(x0, y0, x1, y1);
    #1;
    
    steps = 0;
    while (busy_o) begin
      read_pixel();
      if (valid_o) begin
        case (steps)
          0: begin exp_major = 0; exp_minor = 5; end
          1: begin exp_major = 1; exp_minor = 5; end
          2: begin exp_major = 2; exp_minor = 4; end
          3: begin exp_major = 3; exp_minor = 4; end
          4: begin exp_major = 4; exp_minor = 3; end
          5: begin exp_major = 5; exp_minor = 3; end
          6: begin exp_major = 6; exp_minor = 2; end
          7: begin exp_major = 7; exp_minor = 2; end
          8: begin exp_major = 8; exp_minor = 1; end
          9: begin exp_major = 9; exp_minor = 1; end
          10: begin exp_major = 10; exp_minor = 0; end
          default: $fatal(1, "FAIL [REQ_RASTER_STEP_NEG_SLOPE]: too many steps");
        endcase
        if (major_o !== exp_major || minor_o !== exp_minor)
          $fatal(1, "FAIL [REQ_RASTER_STEP_NEG_SLOPE]: pixel mismatch at step %0d", steps);
        steps++;
      end
    end
    if (steps != 11) $fatal(1, "FAIL [REQ_RASTER_STEP_NEG_SLOPE]: expected 11 pixels, got %0d", steps);
    
    // Test y-major negative slope
    x0 = 5.0; y0 = 0.0; x1 = 0.0; y1 = 10.0;
    start_line(x0, y0, x1, y1);
    #1;
    
    steps = 0;
    while (busy_o) begin
      read_pixel();
      if (valid_o) begin
        case (steps)
          0: begin exp_major = 0; exp_minor = 5; end
          1: begin exp_major = 1; exp_minor = 5; end
          2: begin exp_major = 2; exp_minor = 4; end
          3: begin exp_major = 3; exp_minor = 4; end
          4: begin exp_major = 4; exp_minor = 3; end
          5: begin exp_major = 5; exp_minor = 3; end
          6: begin exp_major = 6; exp_minor = 2; end
          7: begin exp_major = 7; exp_minor = 2; end
          8: begin exp_major = 8; exp_minor = 1; end
          9: begin exp_major = 9; exp_minor = 1; end
          10: begin exp_major = 10; exp_minor = 0; end
          default: $fatal(1, "FAIL [REQ_RASTER_STEP_NEG_SLOPE]: too many steps");
        endcase
        if (major_o !== exp_major || minor_o !== exp_minor)
          $fatal(1, "FAIL [REQ_RASTER_STEP_NEG_SLOPE]: pixel mismatch at step %0d", steps);
        steps++;
      end
    end
    if (steps != 11) $fatal(1, "FAIL [REQ_RASTER_STEP_NEG_SLOPE]: expected 11 pixels, got %0d", steps);
    
    $display("  Negative slope tests passed");
  endtask
  
  // Test 8: Raster done [REQ_RASTER_DONE]
  task test_raster_done();
    logic signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
    
    $display("Testing raster done [REQ_RASTER_DONE]");
    apply_reset();
    
    // Test line completion with reads
    x0 = 0.0; y0 = 0.0; x1 = 3.0; y1 = 0.0;
    start_line(x0, y0, x1, y1);
    #1;
    while (busy_o) begin
      read_pixel();
    end
    if (busy_o !== 0) $fatal(1, "FAIL [REQ_RASTER_DONE]: busy_o not deasserted after completion");
    if (valid_o !== 0) $fatal(1, "FAIL [REQ_RASTER_DONE]: valid_o not cleared after completion");
    
    // Test line completion without reads
    x0 = 0.0; y0 = 0.0; x1 = 3.0; y1 = 0.0;
    start_line(x0, y0, x1, y1);
    #1;
    wait_not_busy();
    if (busy_o !== 0) $fatal(1, "FAIL [REQ_RASTER_DONE]: busy_o not deasserted without reads");
    if (valid_o !== 0) $fatal(1, "FAIL [REQ_RASTER_DONE]: valid_o not cleared without reads");
    
    $display("  Raster done tests passed");
  endtask
  
  // Main test sequence
  initial begin
    $display("Starting Bresenham line testbench");
    
    test_reset();
    test_wait_state();
    test_line_prep();
    test_line_state_init();
    test_raster_validity();
    test_pos_slope();
    test_neg_slope();
    test_raster_done();
    
    $display("ALL TESTS PASSED");
    $finish;
  end
  
  // Timeout watchdog
  initial begin
    #100000;
    $fatal(1, "FAIL: Testbench timeout");
  end
  
endmodule
