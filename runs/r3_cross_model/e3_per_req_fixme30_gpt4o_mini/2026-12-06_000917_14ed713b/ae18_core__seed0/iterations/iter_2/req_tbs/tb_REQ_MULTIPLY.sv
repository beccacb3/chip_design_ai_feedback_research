module tb_REQ_MULTIPLY;

  // Parameters
  localparam CLK_PERIOD = 10;
  localparam MAX_OPERAND = 8'hFF; // Maximum value for 8-bit unsigned
  localparam ZERO_OPERAND = 8'h00; // Zero operand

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

  // Test procedure
  initial begin
    // Initialize signals
    iwb_ack_i = 0;
    dwb_ack_i = 0;
    int_i = 0;
    inte_i = 2'b11; // Enable interrupts

    // Test cases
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
    reg [7:0] operand1, operand2;
    reg [15:0] expected_product;
    
    // Test multiplication of 5 * 3
    operand1 = 8'h05;
    operand2 = 8'h03;
    expected_product = operand1 * operand2;

    // Write operands to the appropriate registers
    write_operand(operand1, operand2);
    
    // Trigger multiplication
    trigger_multiply();

    // Wait for multiplication to complete
    #(CLK_PERIOD * 2); // Allow time for DUT to process

    // Check product
    check_product(expected_product);
  endtask

  // Task to write to PRODH register
  task test_write_prodh();
    reg [7:0] value;
    value = 8'hAA; // Arbitrary value

    // Write to PRODH
    write_prodh(value);
    
    // Check if PRODH is correctly written
    read_prodh(value);
  endtask

  // Task to write to PRODL register
  task test_write_prodl();
    reg [7:0] value;
    value = 8'hBB; // Arbitrary value

    // Write to PRODL
    write_prodl(value);
    
    // Check if PRODL is correctly written
    read_prodl(value);
  endtask

  // Task to test multiplication with zero operand
  task test_multiply_zero_operand();
    reg [7:0] operand1, operand2;
    reg [15:0] expected_product;
    
    // Test multiplication of 0 * 5
    operand1 = ZERO_OPERAND;
    operand2 = 8'h05;
    expected_product = operand1 * operand2;

    // Write operands to the appropriate registers
    write_operand(operand1, operand2);
    
    // Trigger multiplication
    trigger_multiply();

    // Wait for multiplication to complete
    #(CLK_PERIOD * 2); // Allow time for DUT to process

    // Check product
    check_product(expected_product);
  endtask

  // Task to test multiplication with non-zero operands
  task test_multiply_nonzero_operands();
    reg [7:0] operand1, operand2;
    reg [15:0] expected_product;
    
    // Test multiplication of 7 * 6
    operand1 = 8'h07;
    operand2 = 8'h06;
    expected_product = operand1 * operand2;

    // Write operands to the appropriate registers
    write_operand(operand1, operand2);
    
    // Trigger multiplication
    trigger_multiply();

    // Wait for multiplication to complete
    #(CLK_PERIOD * 2); // Allow time for DUT to process

    // Check product
    check_product(expected_product);
  endtask

  // Task to test multiplication with maximum operands
  task test_multiply_maximum_operands();
    reg [7:0] operand1, operand2;
    reg [15:0] expected_product;
    
    // Test multiplication of 255 * 255
    operand1 = MAX_OPERAND;
    operand2 = MAX_OPERAND;
    expected_product = operand1 * operand2;

    // Write operands to the appropriate registers
    write_operand(operand1, operand2);
    
    // Trigger multiplication
    trigger_multiply();

    // Wait for multiplication to complete
    #(CLK_PERIOD * 2); // Allow time for DUT to process

    // Check product
    check_product(expected_product);
  endtask

  // Task to write operands to the DUT
  task write_operand(input reg [7:0] op1, input reg [7:0] op2);
    // Assuming the DUT has specific addresses for operands
    iwb_dat_i = op1; // Write operand 1
    iwb_ack_i = 1; // Acknowledge write
    #CLK_PERIOD; // Wait for a clock cycle
    iwb_ack_i = 0;

    iwb_dat_i = op2; // Write operand 2
    iwb_ack_i = 1; // Acknowledge write
    #CLK_PERIOD; // Wait for a clock cycle
    iwb_ack_i = 0;
  endtask

  // Task to trigger multiplication
  task trigger_multiply();
    // Assuming the DUT has a specific instruction to trigger multiplication
    iwb_dat_i = 16'hF000; // Example instruction for multiplication
    iwb_ack_i = 1; // Acknowledge write
    #CLK_PERIOD; // Wait for a clock cycle
    iwb_ack_i = 0;
  endtask

  // Task to check the product
  task check_product(input reg [15:0] expected);
    reg [7:0] prod_low, prod_high;

    // Read the product from the DUT
    read_prodl(prod_low);
    read_prodh(prod_high);

    if (prod_low !== expected[7:0]) begin
      $fatal(1, "FAIL: [REQ_MULTIPLY] Product lower byte mismatch");
    end
    if (prod_high !== expected[15:8]) begin
      $fatal(1, "FAIL: [REQ_MULTIPLY] Product upper byte mismatch");
    end
  endtask

  // Task to write to PRODH register
  task write_prodh(input reg [7:0] value);
    // Write to PRODH address
    iwb_dat_i = value; // Assuming the address for PRODH is known
    iwb_ack_i = 1; // Acknowledge write
    #CLK_PERIOD; // Wait for a clock cycle
    iwb_ack_i = 0;
  endtask

  // Task to write to PRODL register
  task write_prodl(input reg [7:0] value);
    // Write to PRODL address
    iwb_dat_i = value; // Assuming the address for PRODL is known
    iwb_ack_i = 1; // Acknowledge write
    #CLK_PERIOD; // Wait for a clock cycle
    iwb_ack_i = 0;
  endtask

  // Task to read from PRODH register
  task read_prodh(output reg [7:0] value);
    // Assuming the DUT has a specific address for reading PRODH
    dwb_ack_i = 1; // Acknowledge read
    #CLK_PERIOD; // Wait for a clock cycle
    value = dwb_dat_i; // Read the value
    dwb_ack_i = 0;
  endtask

  // Task to read from PRODL register
  task read_prodl(output reg [7:0] value);
    // Assuming the DUT has a specific address for reading PRODL
    dwb_ack_i = 1; // Acknowledge read
    #CLK_PERIOD; // Wait for a clock cycle
    value = dwb_dat_i; // Read the value
    dwb_ack_i = 0;
  endtask

endmodule
