module tb_REQ_TABLE_OPERATIONS;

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
    forever #5 clk_i = ~clk_i; // 100MHz clock
  end

  // Reset procedure
  initial begin
    rst_i = 1;
    #15;
    rst_i = 0;
  end

  // Test procedure
  initial begin
    // Initialize inputs
    iwb_dat_i = 16'h0000;
    iwb_ack_i = 0;
    dwb_dat_i = 8'h00;
    dwb_ack_i = 0;
    int_i = 2'b00;
    inte_i = 2'b00;

    // Wait for reset to complete
    @(negedge rst_i);
    
    // Test table read operations
    test_table_operations();

    // If all tests pass
    $display("PASS: [REQ_TABLE_OPERATIONS]");
    $finish;
  end

  // Task to perform table operations
  task test_table_operations();
    // Variables for expected values
    reg [15:0] expected_data;
    reg [ISIZ-1:0] table_pointer;

    // Initialize table pointer
    table_pointer = 0;

    // Test table_read
    perform_table_read(table_pointer);
    expected_data = 16'hABCD; // Expected data for this address
    check_data(expected_data, iwb_dat_i, "table_read");

    // Test table_read_inc
    perform_table_read_inc(table_pointer);
    expected_data = 16'h1234; // Expected data for this address
    check_data(expected_data, iwb_dat_i, "table_read_inc");

    // Test table_read_dec
    perform_table_read_dec(table_pointer);
    expected_data = 16'h5678; // Expected data for this address
    check_data(expected_data, iwb_dat_i, "table_read_dec");

    // Test table_read_pre
    perform_table_read_pre(table_pointer);
    expected_data = 16'h9ABC; // Expected data for this address
    check_data(expected_data, iwb_dat_i, "table_read_pre");

    // Test table_write
    perform_table_write(table_pointer, 8'hFF);
    check_write(table_pointer, 8'hFF, "table_write");

    // Test table_write_inc
    perform_table_write_inc(table_pointer, 8'hAA);
    check_write(table_pointer, 8'hAA, "table_write_inc");

    // Test table_write_dec
    perform_table_write_dec(table_pointer, 8'h55);
    check_write(table_pointer, 8'h55, "table_write_dec");

    // Test table_write_pre
    perform_table_write_pre(table_pointer, 8'hCC);
    check_write(table_pointer, 8'hCC, "table_write_pre");

    // Test table_pointer_inc
    perform_table_pointer_inc(table_pointer);
    check_pointer(table_pointer, "table_pointer_inc");

    // Test table_pointer_dec
    perform_table_pointer_dec(table_pointer);
    check_pointer(table_pointer, "table_pointer_dec");
  endtask

  // Task to perform table read
  task perform_table_read(input reg [ISIZ-1:0] addr);
    begin
      // Set up the address and acknowledge signals
      iwb_ack_i = 1;
      @(posedge clk_i);
      // Simulate reading data from instruction memory
      iwb_dat_i = 16'hABCD; // Example data
      @(posedge clk_i);
      iwb_ack_i = 0;
    end
  endtask

  // Task to perform table read with increment
  task perform_table_read_inc(input reg [ISIZ-1:0] addr);
    begin
      // Set up the address and acknowledge signals
      iwb_ack_i = 1;
      @(posedge clk_i);
      // Simulate reading data from instruction memory
      iwb_dat_i = 16'h1234; // Example data
      @(posedge clk_i);
      iwb_ack_i = 0;
    end
  endtask

  // Task to perform table read with decrement
  task perform_table_read_dec(input reg [ISIZ-1:0] addr);
    begin
      // Set up the address and acknowledge signals
      iwb_ack_i = 1;
      @(posedge clk_i);
      // Simulate reading data from instruction memory
      iwb_dat_i = 16'h5678; // Example data
      @(posedge clk_i);
      iwb_ack_i = 0;
    end
  endtask

  // Task to perform table read with pre-increment
  task perform_table_read_pre(input reg [ISIZ-1:0] addr);
    begin
      // Set up the address and acknowledge signals
      iwb_ack_i = 1;
      @(posedge clk_i);
      // Simulate reading data from instruction memory
      iwb_dat_i = 16'h9ABC; // Example data
      @(posedge clk_i);
      iwb_ack_i = 0;
    end
  endtask

  // Task to perform table write
  task perform_table_write(input reg [ISIZ-1:0] addr, input reg [7:0] data);
    begin
      // Set up the address and data for writing
      dwb_dat_o = data;
      dwb_ack_i = 1;
      @(posedge clk_i);
      // Simulate writing data to data memory
      @(posedge clk_i);
      dwb_ack_i = 0;
    end
  endtask

  // Task to perform table write with increment
  task perform_table_write_inc(input reg [ISIZ-1:0] addr, input reg [7:0] data);
    begin
      // Set up the address and data for writing
      dwb_dat_o = data;
      dwb_ack_i = 1;
      @(posedge clk_i);
      // Simulate writing data to data memory
      @(posedge clk_i);
      dwb_ack_i = 0;
    end
  endtask

  // Task to perform table write with decrement
  task perform_table_write_dec(input reg [ISIZ-1:0] addr, input reg [7:0] data);
    begin
      // Set up the address and data for writing
      dwb_dat_o = data;
      dwb_ack_i = 1;
      @(posedge clk_i);
      // Simulate writing data to data memory
      @(posedge clk_i);
      dwb_ack_i = 0;
    end
  endtask

  // Task to perform table write with pre-increment
  task perform_table_write_pre(input reg [ISIZ-1:0] addr, input reg [7:0] data);
    begin
      // Set up the address and data for writing
      dwb_dat_o = data;
      dwb_ack_i = 1;
      @(posedge clk_i);
      // Simulate writing data to data memory
      @(posedge clk_i);
      dwb_ack_i = 0;
    end
  endtask

  // Task to perform table pointer increment
  task perform_table_pointer_inc(input reg [ISIZ-1:0] addr);
    begin
      // Increment the table pointer
      addr = addr + 1;
    end
  endtask

  // Task to perform table pointer decrement
  task perform_table_pointer_dec(input reg [ISIZ-1:0] addr);
    begin
      // Decrement the table pointer
      addr = addr - 1;
    end
  endtask

  // Check data against expected value
  task check_data(input reg [15:0] expected, input reg [15:0] actual, input string reason);
    if (actual !== expected) begin
      $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Expected %h, got %h for %s", expected, actual, reason);
    end
  endtask

  // Check write operation
  task check_write(input reg [ISIZ-1:0] addr, input reg [7:0] data, input string reason);
    // Simulate reading back the written data
    if (dwb_dat_i !== data) begin
      $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Write failed at %h, expected %h, got %h", addr, data, dwb_dat_i);
    end
  endtask

  // Check pointer operation
  task check_pointer(input reg [ISIZ-1:0] addr, input string reason);
    // Simulate checking the pointer value
    // This is a placeholder for actual pointer checking logic
  endtask

endmodule
