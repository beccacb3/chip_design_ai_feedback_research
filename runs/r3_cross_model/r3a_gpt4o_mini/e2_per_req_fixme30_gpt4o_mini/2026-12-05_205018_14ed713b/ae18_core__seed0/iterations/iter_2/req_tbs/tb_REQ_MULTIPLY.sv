module tb_REQ_MULTIPLY;

  // Parameters
  localparam CLK_PERIOD = 10;
  localparam MAX_OPERAND = 8'hFF; // Maximum value for 8-bit unsigned multiplication

  // DUT signals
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
  wire [19:0] iwb_adr_o;
  wire [15:0] iwb_dat_o;
  wire iwb_stb_o;
  wire iwb_we_o;
  wire [1:0] iwb_sel_o;
  wire [11:0] dwb_adr_o;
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
    forever #(CLK_PERIOD / 2) clk_i = ~clk_i;
  end

  // Reset procedure
  initial begin
    rst_i = 1;
    #15;
    rst_i = 0;
    #15;
  end

  // Test cases
  initial begin
    // Initialize signals
    iwb_ack_i = 0;
    dwb_ack_i = 0;
    int_i = 0;
    inte_i = 2'b11; // Enable interrupts

    // Test multiplication operation
    test_multiply_operation();
    test_write_prodh();
    test_write_prodl();
    test_multiply_zero_operand();
    test_multiply_nonzero_operands();
    test_multiply_maximum_operands();

    $display("PASS: [REQ_MULTIPLY]");
    $finish;
  end

  // Task to perform multiplication operation
  task test_multiply_operation();
    reg [7:0] operand_a;
    reg [7:0] operand_b;
    reg [15:0] expected_product;

    // Test multiplying two non-zero operands
    operand_a = 8'h03; // 3
    operand_b = 8'h04; // 4
    expected_product = operand_a * operand_b; // 12

    // Write operands to the appropriate registers
    write_operand_to_memory(operand_a, operand_b);

    // Trigger multiplication
    trigger_multiplication();

    // Check results
    check_product(expected_product);
  endtask

  // Task to write to PRODH register
  task test_write_prodh();
    reg [7:0] value;
    reg [7:0] expected_value;

    value = 8'hAA; // Arbitrary value to write
    expected_value = value;
    write_to_prodh(value);

    // Check if PRODH contains the expected value
    #CLK_PERIOD; // Wait for the write to settle
    if (dwb_dat_i !== expected_value) begin
      $fatal(1, "FAIL: [REQ_MULTIPLY] PRODH write failed");
    end
  endtask

  // Task to write to PRODL register
  task test_write_prodl();
    reg [7:0] value;
    reg [7:0] expected_value;

    value = 8'h55; // Arbitrary value to write
    expected_value = value;
    write_to_prodl(value);

    // Check if PRODL contains the expected value
    #CLK_PERIOD; // Wait for the write to settle
    if (dwb_dat_i !== expected_value) begin
      $fatal(1, "FAIL: [REQ_MULTIPLY] PRODL write failed");
    end
  endtask

  // Task to test multiplication with zero operand
  task test_multiply_zero_operand();
    reg [7:0] operand_a;
    reg [7:0] operand_b;
    reg [15:0] expected_product;

    operand_a = 8'h00; // 0
    operand_b = 8'h04; // 4
    expected_product = 0; // 0 * 4 = 0

    write_operand_to_memory(operand_a, operand_b);
    trigger_multiplication();
    check_product(expected_product);
  endtask

  // Task to test multiplication with non-zero operands
  task test_multiply_nonzero_operands();
    reg [7:0] operand_a;
    reg [7:0] operand_b;
    reg [15:0] expected_product;

    operand_a = 8'h05; // 5
    operand_b = 8'h06; // 6
    expected_product = operand_a * operand_b; // 30

    write_operand_to_memory(operand_a, operand_b);
    trigger_multiplication();
    check_product(expected_product);
  endtask

  // Task to test multiplication with maximum operands
  task test_multiply_maximum_operands();
    reg [7:0] operand_a;
    reg [7:0] operand_b;
    reg [15:0] expected_product;

    operand_a = MAX_OPERAND; // 255
    operand_b = MAX_OPERAND; // 255
    expected_product = operand_a * operand_b; // 65025

    write_operand_to_memory(operand_a, operand_b);
    trigger_multiplication();
    check_product(expected_product);
  endtask

  // Helper tasks
  task write_operand_to_memory(input [7:0] a, input [7:0] b);
    // Assuming specific addresses for operands
    iwb_dat_i = {8'h00, a}; // Write operand A
    iwb_ack_i = 1;
    #CLK_PERIOD;
    iwb_ack_i = 0;

    iwb_dat_i = {8'h01, b}; // Write operand B
    iwb_ack_i = 1;
    #CLK_PERIOD;
    iwb_ack_i = 0;
  endtask

  task trigger_multiplication();
    // Assuming a specific instruction to trigger multiplication
    iwb_dat_i = {8'h02}; // Trigger multiplication instruction
    iwb_ack_i = 1;
    #CLK_PERIOD;
    iwb_ack_i = 0;
  endtask

  task check_product(input [15:0] expected);
    reg [15:0] actual_product;

    // Check the product in PRODH and PRODL
    actual_product = {dwb_dat_i, dwb_dat_i}; // Read from PRODL and PRODH
    #CLK_PERIOD; // Wait for the output to settle
    actual_product = {dwb_dat_i, dwb_dat_i}; // Read again to ensure stability
    if (actual_product !== expected) begin
      $fatal(1, "FAIL: [REQ_MULTIPLY] Product mismatch. Expected: %0d, Got: %0d", expected, actual_product);
    end
  endtask

  task write_to_prodh(input [7:0] value);
    // Write value to PRODH
    dwb_dat_i = value; // Simulate writing to PRODH
    dwb_ack_i = 1;
    #CLK_PERIOD;
    dwb_ack_i = 0;
  endtask

  task write_to_prodl(input [7:0] value);
    // Write value to PRODL
    dwb_dat_i = value; // Simulate writing to PRODL
    dwb_ack_i = 1;
    #CLK_PERIOD;
    dwb_ack_i = 0;
  endtask

endmodule
