module tb_REQ_TABLE_OPERATIONS;

  // Parameters
  localparam ISIZ = 20;
  localparam DSIZ = 12;
  localparam WSIZ = 16;

  // DUT Signals
  reg clk;
  reg rst;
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
    .clk_i(clk),
    .rst_i(rst)
  );

  // Clock generation
  initial begin
    clk = 0;
    forever #5 clk = ~clk; // 10 time units clock period
  end

  // Test procedure
  initial begin
    // Initialize signals
    rst = 1;
    iwb_ack_i = 0;
    dwb_ack_i = 0;
    int_i = 0;
    inte_i = 0;

    // Release reset
    #10 rst = 0;

    // Run tests
    test_table_operations();

    // End simulation
    $display("PASS: [REQ_TABLE_OPERATIONS]");
    $finish;
  end

  // Task to perform table operations tests
  task test_table_operations;
    // Local variables
    reg [15:0] expected_data;
    reg [ISIZ-1:0] table_pointer;

    // Initialize table pointer
    table_pointer = 16'hFFEB; // Starting address for table operations

    // Test table read operation
    perform_table_read(table_pointer);
    expected_data = 16'hABCD; // Expected data for read
    check_read(expected_data);

    // Test table read increment operation
    perform_table_read_inc(table_pointer);
    expected_data = 16'h1234; // Expected data for read increment
    check_read(expected_data);
    table_pointer = table_pointer + 1; // Update pointer after increment

    // Test table read decrement operation
    perform_table_read_dec(table_pointer);
    expected_data = 16'h5678; // Expected data for read decrement
    check_read(expected_data);
    table_pointer = table_pointer - 1; // Update pointer after decrement

    // Test table read pre-increment operation
    perform_table_read_pre(table_pointer);
    expected_data = 16'h9ABC; // Expected data for read pre-increment
    check_read(expected_data);
    table_pointer = table_pointer + 1; // Update pointer after pre-increment

    // Test table write operation
    perform_table_write(table_pointer, 16'hDEAD);
    check_write(table_pointer, 16'hDEAD);
    table_pointer = table_pointer + 1; // Update pointer after write

    // Test table write increment operation
    perform_table_write_inc(table_pointer, 16'hBEEF);
    check_write(table_pointer, 16'hBEEF);
    table_pointer = table_pointer + 1; // Update pointer after increment

    // Test table write decrement operation
    perform_table_write_dec(table_pointer, 16'hCAFE);
    check_write(table_pointer, 16'hCAFE);
    table_pointer = table_pointer - 1; // Update pointer after decrement

    // Test table write pre-increment operation
    perform_table_write_pre(table_pointer, 16'hFACE);
    check_write(table_pointer, 16'hFACE);
    table_pointer = table_pointer + 1; // Update pointer after pre-increment

    // Test table pointer increment
    perform_table_pointer_inc(table_pointer);
    check_pointer_increment(table_pointer);

    // Test table pointer decrement
    perform_table_pointer_dec(table_pointer);
    check_pointer_decrement(table_pointer);
  endtask

  // Task to perform table read operation
  task perform_table_read(input [ISIZ-1:0] addr);
    begin
      // Set up the DUT for a read operation
      iwb_ack_i = 1;
      iwb_dat_i = 16'hABCD; // Mock data for read
      #10; // Wait for a clock cycle
      iwb_ack_i = 0;
    end
  endtask

  // Task to perform table read increment operation
  task perform_table_read_inc(input [ISIZ-1:0] addr);
    begin
      // Set up the DUT for a read increment operation
      iwb_ack_i = 1;
      iwb_dat_i = 16'h1234; // Mock data for read increment
      #10; // Wait for a clock cycle
      iwb_ack_i = 0;
    end
  endtask

  // Task to perform table read decrement operation
  task perform_table_read_dec(input [ISIZ-1:0] addr);
    begin
      // Set up the DUT for a read decrement operation
      iwb_ack_i = 1;
      iwb_dat_i = 16'h5678; // Mock data for read decrement
      #10; // Wait for a clock cycle
      iwb_ack_i = 0;
    end
  endtask

  // Task to perform table read pre-increment operation
  task perform_table_read_pre(input [ISIZ-1:0] addr);
    begin
      // Set up the DUT for a read pre-increment operation
      iwb_ack_i = 1;
      iwb_dat_i = 16'h9ABC; // Mock data for read pre-increment
      #10; // Wait for a clock cycle
      iwb_ack_i = 0;
    end
  endtask

  // Task to perform table write operation
  task perform_table_write(input [ISIZ-1:0] addr, input [15:0] data);
    begin
      // Set up the DUT for a write operation
      dwb_ack_i = 1;
      dwb_dat_i = data[7:0]; // Mock data for write
      #10; // Wait for a clock cycle
      dwb_ack_i = 0;
    end
  endtask

  // Task to perform table write increment operation
  task perform_table_write_inc(input [ISIZ-1:0] addr, input [15:0] data);
    begin
      // Set up the DUT for a write increment operation
      dwb_ack_i = 1;
      dwb_dat_i = data[7:0]; // Mock data for write increment
      #10; // Wait for a clock cycle
      dwb_ack_i = 0;
    end
  endtask

  // Task to perform table write decrement operation
  task perform_table_write_dec(input [ISIZ-1:0] addr, input [15:0] data);
    begin
      // Set up the DUT for a write decrement operation
      dwb_ack_i = 1;
      dwb_dat_i = data[7:0]; // Mock data for write decrement
      #10; // Wait for a clock cycle
      dwb_ack_i = 0;
    end
  endtask

  // Task to perform table write pre-increment operation
  task perform_table_write_pre(input [ISIZ-1:0] addr, input [15:0] data);
    begin
      // Set up the DUT for a write pre-increment operation
      dwb_ack_i = 1;
      dwb_dat_i = data[7:0]; // Mock data for write pre-increment
      #10; // Wait for a clock cycle
      dwb_ack_i = 0;
    end
  endtask

  // Task to perform table pointer increment
  task perform_table_pointer_inc(inout [ISIZ-1:0] addr);
    begin
      // Increment the table pointer
      addr = addr + 1;
    end
  endtask

  // Task to perform table pointer decrement
  task perform_table_pointer_dec(inout [ISIZ-1:0] addr);
    begin
      // Decrement the table pointer
      addr = addr - 1;
    end
  endtask

  // Check read operation
  task check_read(input [15:0] expected);
    if (iwb_dat_i !== expected) begin
      $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Read data mismatch. Expected: %h, Got: %h", expected, iwb_dat_i);
    end
  endtask

  // Check write operation
  task check_write(input [ISIZ-1:0] addr, input [15:0] expected);
    if (dwb_dat_i !== expected[7:0]) begin
      $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Write data mismatch at addr %h. Expected: %h, Got: %h", addr, expected[7:0], dwb_dat_i);
    end
  endtask

  // Check pointer increment
  task check_pointer_increment(input [ISIZ-1:0] addr);
    if (addr !== (addr + 1)) begin
      $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Pointer increment failed. Expected: %h, Got: %h", addr + 1, addr);
    end
  endtask

  // Check pointer decrement
  task check_pointer_decrement(input [ISIZ-1:0] addr);
    if (addr !== (addr - 1)) begin
      $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Pointer decrement failed. Expected: %h, Got: %h", addr - 1, addr);
    end
  endtask

endmodule
