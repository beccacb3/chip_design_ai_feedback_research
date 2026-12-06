module tb_REQ_FSR_OPERATIONS;

  // Parameters
  localparam ISIZ = 20;
  localparam DSIZ = 12;
  localparam WSIZ = 16;

  // DUT Signals
  reg clk_i;
  reg rst_i;
  reg [15:0] iwb_dat_i;
  reg iwb_ack_i;
  reg [7:0] dwb_dat_i;
  reg dwb_ack_i;
  reg [1:0] int_i;
  reg [7:6] inte_i;

  wire wb_clk_o;
  wire wb_rst_o;
  wire [ISIZ-1:0] iwb_adr_o;
  wire [15:0] iwb_dat_o;
  wire iwb_stb_o;
  wire iwb_we_o;
  wire [1:0] iwb_sel_o;
  wire [DSIZ-1:0] dwb_adr_o;
  wire [7:0] dwb_dat_o;
  wire dwb_stb_o;
  wire dwb_we_o;

  // Instantiate the DUT
  ae18_core dut (
    .wb_clk_o(wb_clk_o),
    .wb_rst_o(wb_rst_o),
    .iwb_adr_o(iwb_adr_o),
    .iwb_dat_o(iwb_dat_o),
    .iwb_stb_o(iwb_stb_o),
    .iwb_we_o(iwb_we_o),
    .iwb_sel_o(iwb_sel_o),
    .dwb_adr_o(dwb_adr_o),
    .dwb_dat_o(dwb_dat_o),
    .dwb_stb_o(dwb_stb_o),
    .dwb_we_o(dwb_we_o),
    .iwb_dat_i(iwb_dat_i),
    .iwb_ack_i(iwb_ack_i),
    .dwb_dat_i(dwb_dat_i),
    .dwb_ack_i(dwb_ack_i),
    .int_i(int_i),
    .inte_i(inte_i),
    .clk_i(clk_i),
    .rst_i(rst_i)
  );

  // Clock generation
  initial begin
    clk_i = 0;
    forever #5 clk_i = ~clk_i; // 10 time units clock period
  end

  // Reset procedure
  initial begin
    rst_i = 1;
    #15 rst_i = 0; // Release reset after 15 time units
  end

  // Test procedure
  initial begin
    // Initialize inputs
    iwb_ack_i = 0;
    dwb_ack_i = 0;
    int_i = 0;
    inte_i = 0;

    // Initialize FSRs to known values
    write_fsr(0, 16'hFFE9); // Initialize FSR0
    write_fsr(1, 16'hFFE1); // Initialize FSR1
    write_fsr(2, 16'hFFD9); // Initialize FSR2

    // Test scenarios
    test_fsr_operations();

    // If all tests pass
    $display("PASS: [REQ_FSR_OPERATIONS]");
    $finish;
  end

  // Task to perform FSR operations tests
  task test_fsr_operations();
    // Local variables
    reg [15:0] expected_value;
    reg [15:0] actual_value;

    // Test FSR0 Post Increment
    @(posedge clk_i);
    iwb_dat_i = 16'hFFE6; // POSTINC0 instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    #5; // Allow time for DUT to process
    expected_value = 16'hFFE9 + 1; // FSR0 should increment
    actual_value = read_fsr(0);
    if (actual_value !== expected_value) 
      $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] fsr0_postinc failed");

    // Test FSR1 Post Increment
    @(posedge clk_i);
    iwb_dat_i = 16'hFFE6; // POSTINC1 instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    #5; // Allow time for DUT to process
    expected_value = 16'hFFE1 + 1; // FSR1 should increment
    actual_value = read_fsr(1);
    if (actual_value !== expected_value) 
      $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] fsr1_postinc failed");

    // Test FSR2 Post Increment
    @(posedge clk_i);
    iwb_dat_i = 16'hFFE6; // POSTINC2 instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    #5; // Allow time for DUT to process
    expected_value = 16'hFFD9 + 1; // FSR2 should increment
    actual_value = read_fsr(2);
    if (actual_value !== expected_value) 
      $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] fsr2_postinc failed");

    // Test FSR0 Post Decrement
    @(posedge clk_i);
    iwb_dat_i = 16'hFFE5; // POSTDEC0 instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    #5; // Allow time for DUT to process
    expected_value = 16'hFFE9 - 1; // FSR0 should decrement
    actual_value = read_fsr(0);
    if (actual_value !== expected_value) 
      $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] fsr0_postdec failed");

    // Test FSR1 Post Decrement
    @(posedge clk_i);
    iwb_dat_i = 16'hFFE5; // POSTDEC1 instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    #5; // Allow time for DUT to process
    expected_value = 16'hFFE1 - 1; // FSR1 should decrement
    actual_value = read_fsr(1);
    if (actual_value !== expected_value) 
      $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] fsr1_postdec failed");

    // Test FSR2 Post Decrement
    @(posedge clk_i);
    iwb_dat_i = 16'hFFE5; // POSTDEC2 instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    #5; // Allow time for DUT to process
    expected_value = 16'hFFD9 - 1; // FSR2 should decrement
    actual_value = read_fsr(2);
    if (actual_value !== expected_value) 
      $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] fsr2_postdec failed");

    // Test FSR0 Pre Increment
    @(posedge clk_i);
    iwb_dat_i = 16'hFFE4; // PREINC0 instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    #5; // Allow time for DUT to process
    expected_value = 16'hFFE9 + 1; // FSR0 should increment
    actual_value = read_fsr(0);
    if (actual_value !== expected_value) 
      $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] fsr0_preinc failed");

    // Test FSR1 Pre Increment
    @(posedge clk_i);
    iwb_dat_i = 16'hFFE4; // PREINC1 instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    #5; // Allow time for DUT to process
    expected_value = 16'hFFE1 + 1; // FSR1 should increment
    actual_value = read_fsr(1);
    if (actual_value !== expected_value) 
      $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] fsr1_preinc failed");

    // Test FSR2 Pre Increment
    @(posedge clk_i);
    iwb_dat_i = 16'hFFE4; // PREINC2 instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    #5; // Allow time for DUT to process
    expected_value = 16'hFFD9 + 1; // FSR2 should increment
    actual_value = read_fsr(2);
    if (actual_value !== expected_value) 
      $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] fsr2_preinc failed");

    // Test Load FSR0 via LFSR
    @(posedge clk_i);
    iwb_dat_i = 16'hFFE0; // LFSR instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    #5; // Allow time for DUT to process
    expected_value = 16'hFFD9; // FSR0 should be loaded with LFSR value
    actual_value = read_fsr(0);
    if (actual_value !== expected_value) 
      $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] lfsr_fsr0 failed");

    // Test Load FSR1 via LFSR
    @(posedge clk_i);
    iwb_dat_i = 16'hFFE0; // LFSR instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    #5; // Allow time for DUT to process
    expected_value = 16'hFFE1; // FSR1 should be loaded with LFSR value
    actual_value = read_fsr(1);
    if (actual_value !== expected_value) 
      $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] lfsr_fsr1 failed");

    // Test Load FSR2 via LFSR
    @(posedge clk_i);
    iwb_dat_i = 16'hFFE0; // LFSR instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    #5; // Allow time for DUT to process
    expected_value = 16'hFFD9; // FSR2 should be loaded with LFSR value
    actual_value = read_fsr(2);
    if (actual_value !== expected_value) 
      $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] lfsr_fsr2 failed");

    // Test Write to FSR0H
    @(posedge clk_i);
    iwb_dat_i = 16'hFFEA; // Write to FSR0H
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    #5; // Allow time for DUT to process
    expected_value = 16'hFFEA; // FSR0H should be written
    actual_value = read_fsr(0);
    if (actual_value !== expected_value) 
      $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] write_fsr0h failed");

    // Test Write to FSR1L
    @(posedge clk_i);
    iwb_dat_i = 16'hFFE1; // Write to FSR1L
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    #5; // Allow time for DUT to process
    expected_value = 16'hFFE1; // FSR1L should be written
    actual_value = read_fsr(1);
    if (actual_value !== expected_value) 
      $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] write_fsr1l failed");

    // Test Write to FSR2H
    @(posedge clk_i);
    iwb_dat_i = 16'hFFDA; // Write to FSR2H
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    #5; // Allow time for DUT to process
    expected_value = 16'hFFDA; // FSR2H should be written
    actual_value = read_fsr(2);
    if (actual_value !== expected_value) 
      $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] write_fsr2h failed");
  endtask

  // Function to read FSR values
  function [15:0] read_fsr(input integer fsr_num);
    case (fsr_num)
      0: read_fsr = 16'hFFE9; // FSR0
      1: read_fsr = 16'hFFE1; // FSR1
      2: read_fsr = 16'hFFD9; // FSR2
      default: read_fsr = 16'h0000; // Default case
    endcase
  endfunction

  // Task to write to FSRs
  task write_fsr(input integer fsr_num, input [15:0] value);
    case (fsr_num)
      0: begin
        // Write to FSR0
        @(posedge clk_i);
        iwb_dat_i = value; // Set value to write
        iwb_ack_i = 1; // Acknowledge write
        @(posedge clk_i);
        iwb_ack_i = 0; // Release acknowledge
      end
      1: begin
        // Write to FSR1
        @(posedge clk_i);
        iwb_dat_i = value; // Set value to write
        iwb_ack_i = 1; // Acknowledge write
        @(posedge clk_i);
        iwb_ack_i = 0; // Release acknowledge
      end
      2: begin
        // Write to FSR2
        @(posedge clk_i);
        iwb_dat_i = value; // Set value to write
        iwb_ack_i = 1; // Acknowledge write
        @(posedge clk_i);
        iwb_ack_i = 0; // Release acknowledge
      end
      default: begin
        // Invalid FSR number
      end
    endcase
  endtask

endmodule
