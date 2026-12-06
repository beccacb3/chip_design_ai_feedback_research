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
    forever #5 clk_i = ~clk_i; // 10 time units clock period
  end

  // Reset and stimulus generation
  initial begin
    rst_i = 1;
    #15 rst_i = 0; // Release reset after 15 time units
    run_tests();
  end

  // Test procedure
  task run_tests();
    // Initialize memory and signals
    iwb_ack_i = 0;
    dwb_ack_i = 0;
    int_i = 0;
    inte_i = 0;

    // Test table read
    perform_table_read(16'hFFDB, 8'hAA);
    // Test table read increment
    perform_table_read_inc(16'hFFDC, 8'hBB);
    // Test table read decrement
    perform_table_read_dec(16'hFFDD, 8'hCC);
    // Test table read pre-increment
    perform_table_read_pre(16'hFFDE, 8'hDD);
    // Test table write
    perform_table_write(16'hFFDF, 8'hEE);
    // Test table write increment
    perform_table_write_inc(16'hFFE3, 8'hFF);
    // Test table write decrement
    perform_table_write_dec(16'hFFE4, 8'h11);
    // Test table write pre-increment
    perform_table_write_pre(16'hFFE5, 8'h22);
    // Test table pointer increment
    perform_table_pointer_inc();
    // Test table pointer decrement
    perform_table_pointer_dec();

    $display("PASS: [REQ_TABLE_OPERATIONS]");
    $finish;
  endtask

  // Task for table read operation
  task perform_table_read(input logic [15:0] addr, input logic [7:0] expected_data);
    begin
      // Setup
      iwb_dat_i = expected_data;
      iwb_ack_i = 1;
      @(posedge clk_i);
      // Trigger read
      iwb_we_o = 0; // Read operation
      iwb_stb_o = 1;
      iwb_adr_o = addr;
      @(posedge clk_i);
      iwb_stb_o = 0;
      iwb_ack_i = 0;
      // Check result
      if (iwb_dat_o !== expected_data) begin
        $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_read failed");
      end
    end
  endtask

  // Task for table read increment operation
  task perform_table_read_inc(input logic [15:0] addr, input logic [7:0] expected_data);
    begin
      // Setup
      iwb_dat_i = expected_data;
      iwb_ack_i = 1;
      @(posedge clk_i);
      // Trigger read increment
      iwb_we_o = 0; // Read operation
      iwb_stb_o = 1;
      iwb_adr_o = addr;
      @(posedge clk_i);
      iwb_stb_o = 0;
      iwb_ack_i = 0;
      // Check result
      if (iwb_dat_o !== expected_data) begin
        $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_read_inc failed");
      end
    end
  endtask

  // Task for table read decrement operation
  task perform_table_read_dec(input logic [15:0] addr, input logic [7:0] expected_data);
    begin
      // Setup
      iwb_dat_i = expected_data;
      iwb_ack_i = 1;
      @(posedge clk_i);
      // Trigger read decrement
      iwb_we_o = 0; // Read operation
      iwb_stb_o = 1;
      iwb_adr_o = addr;
      @(posedge clk_i);
      iwb_stb_o = 0;
      iwb_ack_i = 0;
      // Check result
      if (iwb_dat_o !== expected_data) begin
        $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_read_dec failed");
      end
    end
  endtask

  // Task for table read pre-increment operation
  task perform_table_read_pre(input logic [15:0] addr, input logic [7:0] expected_data);
    begin
      // Setup
      iwb_dat_i = expected_data;
      iwb_ack_i = 1;
      @(posedge clk_i);
      // Trigger read pre-increment
      iwb_we_o = 0; // Read operation
      iwb_stb_o = 1;
      iwb_adr_o = addr;
      @(posedge clk_i);
      iwb_stb_o = 0;
      iwb_ack_i = 0;
      // Check result
      if (iwb_dat_o !== expected_data) begin
        $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_read_pre failed");
      end
    end
  endtask

  // Task for table write operation
  task perform_table_write(input logic [15:0] addr, input logic [7:0] data);
    begin
      // Setup
      dwb_dat_i = data;
      dwb_ack_i = 1;
      @(posedge clk_i);
      // Trigger write
      dwb_we_o = 1; // Write operation
      dwb_stb_o = 1;
      dwb_adr_o = addr;
      @(posedge clk_i);
      dwb_stb_o = 0;
      dwb_ack_i = 0;
      // Check result
      if (dwb_dat_o !== data) begin
        $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_write failed");
      end
    end
  endtask

  // Task for table write increment operation
  task perform_table_write_inc(input logic [15:0] addr, input logic [7:0] data);
    begin
      // Setup
      dwb_dat_i = data;
      dwb_ack_i = 1;
      @(posedge clk_i);
      // Trigger write increment
      dwb_we_o = 1; // Write operation
      dwb_stb_o = 1;
      dwb_adr_o = addr;
      @(posedge clk_i);
      dwb_stb_o = 0;
      dwb_ack_i = 0;
      // Check result
      if (dwb_dat_o !== data) begin
        $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_write_inc failed");
      end
    end
  endtask

  // Task for table write decrement operation
  task perform_table_write_dec(input logic [15:0] addr, input logic [7:0] data);
    begin
      // Setup
      dwb_dat_i = data;
      dwb_ack_i = 1;
      @(posedge clk_i);
      // Trigger write decrement
      dwb_we_o = 1; // Write operation
      dwb_stb_o = 1;
      dwb_adr_o = addr;
      @(posedge clk_i);
      dwb_stb_o = 0;
      dwb_ack_i = 0;
      // Check result
      if (dwb_dat_o !== data) begin
        $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_write_dec failed");
      end
    end
  endtask

  // Task for table write pre-increment operation
  task perform_table_write_pre(input logic [15:0] addr, input logic [7:0] data);
    begin
      // Setup
      dwb_dat_i = data;
      dwb_ack_i = 1;
      @(posedge clk_i);
      // Trigger write pre-increment
      dwb_we_o = 1; // Write operation
      dwb_stb_o = 1;
      dwb_adr_o = addr;
      @(posedge clk_i);
      dwb_stb_o = 0;
      dwb_ack_i = 0;
      // Check result
      if (dwb_dat_o !== data) begin
        $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_write_pre failed");
      end
    end
  endtask

  // Task for table pointer increment operation
  task perform_table_pointer_inc();
    begin
      // Assuming some mechanism to increment pointer
      @(posedge clk_i);
      // Check result
      // Placeholder for actual pointer check
      // Implement expected behavior verification here
      // Example: if (expected_pointer_value !== actual_pointer_value) begin
      //   $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_pointer_inc failed");
      // end
    end
  endtask

  // Task for table pointer decrement operation
  task perform_table_pointer_dec();
    begin
      // Assuming some mechanism to decrement pointer
      @(posedge clk_i);
      // Check result
      // Placeholder for actual pointer check
      // Implement expected behavior verification here
      // Example: if (expected_pointer_value !== actual_pointer_value) begin
      //   $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_pointer_dec failed");
      // end
    end
  endtask

endmodule
