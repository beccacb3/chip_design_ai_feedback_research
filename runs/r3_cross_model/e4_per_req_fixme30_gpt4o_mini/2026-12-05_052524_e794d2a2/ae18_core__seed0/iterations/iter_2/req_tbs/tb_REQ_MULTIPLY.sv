module tb_REQ_MULTIPLY;

  // Parameters
  localparam CLK_PERIOD = 10;
  localparam MAX_OPERAND = 8'hFF; // Maximum value for 8-bit unsigned
  localparam ZERO_OPERAND = 8'h00; // Zero operand

  // DUT signals
  logic clk_i;
  logic rst_i;
  logic [15:0] iwb_dat_i;
  logic iwb_ack_i;
  logic [7:0] dwb_dat_i;
  logic dwb_ack_i;
  logic [1:0] int_i;
  logic [7:6] inte_i;
  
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
    #(CLK_PERIOD) rst_i = 0;
    #(CLK_PERIOD * 2); // Wait for reset to settle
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
    logic [7:0] operand1 = 8'h03; // Example operand
    logic [7:0] operand2 = 8'h04; // Example operand
    logic [15:0] expected_product;

    // Write operands to WREG (assumed address)
    write_to_register(16'hFFE8, operand1); // Write first operand
    write_to_register(16'hFFE8, operand2); // Write second operand

    // Trigger multiplication (assumed instruction)
    write_to_register(16'h0000, 16'hF000); // Opcode for multiplication

    // Wait for multiplication to complete
    #(CLK_PERIOD * 5);

    // Check product
    expected_product = operand1 * operand2;
    if (dwb_dat_i !== expected_product[7:0]) begin
      $fatal(1, "FAIL: [REQ_MULTIPLY] Product in PRODL is incorrect");
    end
    if (dwb_dat_i !== expected_product[15:8]) begin
      $fatal(1, "FAIL: [REQ_MULTIPLY] Product in PRODH is incorrect");
    end
  endtask

  // Task to write to PRODH
  task test_write_prodh();
    logic [7:0] value = 8'hAA; // Example value
    write_to_register(12'hFFF4, value); // Write to PRODH

    // Check if written value is correct
    if (dwb_dat_i !== value) begin
      $fatal(1, "FAIL: [REQ_MULTIPLY] Write to PRODH failed");
    end
  endtask

  // Task to write to PRODL
  task test_write_prodl();
    logic [7:0] value = 8'hBB; // Example value
    write_to_register(12'hFFF3, value); // Write to PRODL

    // Check if written value is correct
    if (dwb_dat_i !== value) begin
      $fatal(1, "FAIL: [REQ_MULTIPLY] Write to PRODL failed");
    end
  endtask

  // Task to test multiplication with zero operand
  task test_multiply_zero_operand();
    logic [7:0] operand1 = ZERO_OPERAND; // Zero operand
    logic [7:0] operand2 = 8'h04; // Non-zero operand
    logic [15:0] expected_product = 0;

    // Write operands and perform multiplication
    write_to_register(16'hFFE8, operand1); // Write first operand
    write_to_register(16'hFFE8, operand2); // Write second operand
    write_to_register(16'h0000, 16'hF000); // Opcode for multiplication

    // Wait for multiplication to complete
    #(CLK_PERIOD * 5);

    // Check product
    if (dwb_dat_i !== expected_product[7:0]) begin
      $fatal(1, "FAIL: [REQ_MULTIPLY] Product in PRODL is incorrect for zero operand");
    end
    if (dwb_dat_i !== expected_product[15:8]) begin
      $fatal(1, "FAIL: [REQ_MULTIPLY] Product in PRODH is incorrect for zero operand");
    end
  endtask

  // Task to test multiplication with non-zero operands
  task test_multiply_nonzero_operands();
    logic [7:0] operand1 = 8'h02; // Example operand
    logic [7:0] operand2 = 8'h03; // Example operand
    logic [15:0] expected_product = operand1 * operand2;

    // Write operands and perform multiplication
    write_to_register(16'hFFE8, operand1); // Write first operand
    write_to_register(16'hFFE8, operand2); // Write second operand
    write_to_register(16'h0000, 16'hF000); // Opcode for multiplication

    // Wait for multiplication to complete
    #(CLK_PERIOD * 5);

    // Check product
    if (dwb_dat_i !== expected_product[7:0]) begin
      $fatal(1, "FAIL: [REQ_MULTIPLY] Product in PRODL is incorrect for non-zero operands");
    end
    if (dwb_dat_i !== expected_product[15:8]) begin
      $fatal(1, "FAIL: [REQ_MULTIPLY] Product in PRODH is incorrect for non-zero operands");
    end
  endtask

  // Task to test multiplication with maximum operands
  task test_multiply_maximum_operands();
    logic [7:0] operand1 = MAX_OPERAND; // Maximum operand
    logic [7:0] operand2 = MAX_OPERAND; // Maximum operand
    logic [15:0] expected_product = operand1 * operand2;

    // Write operands and perform multiplication
    write_to_register(16'hFFE8, operand1); // Write first operand
    write_to_register(16'hFFE8, operand2); // Write second operand
    write_to_register(16'h0000, 16'hF000); // Opcode for multiplication

    // Wait for multiplication to complete
    #(CLK_PERIOD * 5);

    // Check product
    if (dwb_dat_i !== expected_product[7:0]) begin
      $fatal(1, "FAIL: [REQ_MULTIPLY] Product in PRODL is incorrect for maximum operands");
    end
    if (dwb_dat_i !== expected_product[15:8]) begin
      $fatal(1, "FAIL: [REQ_MULTIPLY] Product in PRODH is incorrect for maximum operands");
    end
  endtask

  // Task to write to a register
  task write_to_register(input logic [11:0] address, input logic [7:0] data);
    // Drive the DUT signals through procedural assignments
    dwb_adr_o <= address; // Set address
    dwb_dat_o <= data;    // Set data
    dwb_we_o <= 1;        // Enable write
    dwb_stb_o <= 1;       // Strobe signal
    #(CLK_PERIOD);        // Wait for a clock cycle
    dwb_we_o <= 0;        // Disable write
    dwb_stb_o <= 0;       // Disable strobe
  endtask

endmodule
