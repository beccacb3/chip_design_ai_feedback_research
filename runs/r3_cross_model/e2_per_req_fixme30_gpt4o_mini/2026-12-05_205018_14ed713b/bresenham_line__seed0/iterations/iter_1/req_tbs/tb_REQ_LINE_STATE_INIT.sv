module tb_REQ_LINE_STATE_INIT;

  // Parameters
  localparam point_width = 16;
  localparam subpixel_width = 16;

  // DUT Signals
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

  // Instantiate the DUT
  bresenham_line dut (
    .clk_i(clk_i),
    .rst_i(rst_i),
    .pixel0_x_i(pixel0_x_i),
    .pixel0_y_i(pixel0_y_i),
    .pixel1_x_i(pixel1_x_i),
    .pixel1_y_i(pixel1_y_i),
    .draw_line_i(draw_line_i),
    .read_pixel_i(read_pixel_i),
    .busy_o(busy_o),
    .valid_o(valid_o),
    .major_o(major_o),
    .minor_o(minor_o),
    .x_major_o(x_major_o)
  );

  // Clock generation
  initial begin
    clk_i = 0;
    forever #5 clk_i = ~clk_i; // 10 time units clock period
  end

  // Test procedure
  initial begin
    // Reset DUT
    rst_i = 1;
    #10;
    rst_i = 0;

    // Test case 1: x_major_init
    test_x_major_init();

    // Test case 2: y_major_init
    test_y_major_init();

    // Test case 3: left_inside
    test_left_inside();

    // Test case 4: left_outside
    test_left_outside();

    $display("PASS: [REQ_LINE_STATE_INIT]");
    $finish;
  end

  // Task for x_major_init
  task test_x_major_init;
    begin
      pixel0_x_i = 10;
      pixel0_y_i = 5;
      pixel1_x_i = 20;
      pixel1_y_i = 15;
      draw_line_i = 1;
      #10; // Wait for the next clock edge
      draw_line_i = 0;

      // Wait for line_state
      wait(dut.state == dut.line_state);
      #10; // Wait for outputs to settle

      if (major_o !== 10) 
        $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] major_o not initialized correctly in x_major_init");
      if (minor_o !== 5) 
        $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] minor_o not initialized correctly in x_major_init");
      if (dut.major_goal !== 20) 
        $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] major_goal not initialized correctly in x_major_init");
      if (busy_o !== 1) 
        $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] busy_o not set in x_major_init");
      if (valid_o !== 1) 
        $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] valid_o not set in x_major_init");
    end
  endtask

  // Task for y_major_init
  task test_y_major_init;
    begin
      pixel0_x_i = 5;
      pixel0_y_i = 10;
      pixel1_x_i = 15;
      pixel1_y_i = 20;
      draw_line_i = 1;
      #10; // Wait for the next clock edge
      draw_line_i = 0;

      // Wait for line_state
      wait(dut.state == dut.line_state);
      #10; // Wait for outputs to settle

      if (major_o !== 10) 
        $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] major_o not initialized correctly in y_major_init");
      if (minor_o !== 5) 
        $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] minor_o not initialized correctly in y_major_init");
      if (dut.major_goal !== 20) 
        $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] major_goal not initialized correctly in y_major_init");
      if (busy_o !== 1) 
        $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] busy_o not set in y_major_init");
      if (valid_o !== 1) 
        $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] valid_o not set in y_major_init");
    end
  endtask

  // Task for left_inside
  task test_left_inside;
    begin
      pixel0_x_i = 10;
      pixel0_y_i = 10;
      pixel1_x_i = 15;
      pixel1_y_i = 15;
      draw_line_i = 1;
      #10; // Wait for the next clock edge
      draw_line_i = 0;

      // Wait for line_state
      wait(dut.state == dut.line_state);
      #10; // Wait for outputs to settle

      if (major_o !== 10) 
        $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] major_o not initialized correctly in left_inside");
      if (minor_o !== 10) 
        $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] minor_o not initialized correctly in left_inside");
      if (dut.major_goal !== 15) 
        $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] major_goal not initialized correctly in left_inside");
      if (busy_o !== 1) 
        $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] busy_o not set in left_inside");
      if (valid_o !== 1) 
        $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] valid_o not set in left_inside");
    end
  endtask

  // Task for left_outside
  task test_left_outside;
    begin
      pixel0_x_i = -10;
      pixel0_y_i = -10;
      pixel1_x_i = 15;
      pixel1_y_i = 15;
      draw_line_i = 1;
      #10; // Wait for the next clock edge
      draw_line_i = 0;

      // Wait for line_state
      wait(dut.state == dut.line_state);
      #10; // Wait for outputs to settle

      if (major_o !== -10) 
        $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] major_o not initialized correctly in left_outside");
      if (minor_o !== -10) 
        $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] minor_o not initialized correctly in left_outside");
      if (dut.major_goal !== 15) 
        $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] major_goal not initialized correctly in left_outside");
      if (busy_o !== 1) 
        $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] busy_o not set in left_outside");
      if (valid_o !== 0) 
        $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] valid_o not set in left_outside");
    end
  endtask

endmodule
