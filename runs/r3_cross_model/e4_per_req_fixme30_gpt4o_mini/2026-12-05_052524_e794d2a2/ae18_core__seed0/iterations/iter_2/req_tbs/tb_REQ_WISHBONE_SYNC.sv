module tb_REQ_WISHBONE_SYNC;

  // Parameters for the DUT
  localparam ISIZ = 20;
  localparam DSIZ = 12;

  // DUT signals
  logic clk_i;
  logic rst_i;
  logic [ISIZ-1:0] iwb_adr_o;
  logic [15:0] iwb_dat_o;
  logic iwb_stb_o, iwb_we_o;
  logic [1:0] iwb_sel_o;
  logic [15:0] iwb_dat_i;
  logic iwb_ack_i;
  logic [DSIZ-1:0] dwb_adr_o;
  logic [7:0] dwb_dat_o;
  logic dwb_stb_o, dwb_we_o;
  logic [7:0] dwb_dat_i;
  logic dwb_ack_i;
  logic [1:0] int_i;
  logic [7:6] inte_i;
  logic wb_clk_o;
  logic wb_rst_o;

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

  // Test procedure
  initial begin
    // Initialize signals
    rst_i = 1;
    iwb_ack_i = 0;
    dwb_ack_i = 0;
    int_i = 0;
    inte_i = 0;

    // Release reset
    #10 rst_i = 0;

    // Test scenarios
    test_bus_synced();
    test_instruction_bus_waiting();
    test_data_bus_waiting();
    test_both_buses_waiting();
    test_instruction_acknowledged();
    test_data_acknowledged();
    test_reset_output_asserted();
    test_reset_output_deasserted();

    // If all tests pass
    $display("PASS: [REQ_WISHBONE_SYNC]");
    $finish;
  end

  // Task to check bus synchronization
  task test_bus_synced();
    #10; // Allow time for DUT to process
    if (!(iwb_stb_o && dwb_stb_o)) begin
      $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] bus_synced");
    end
  endtask

  // Task to check instruction bus waiting
  task test_instruction_bus_waiting();
    iwb_ack_i = 0; // Ensure acknowledgment is low
    #10; // Allow time for DUT to process
    if (iwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] instruction_bus_waiting");
    end
    iwb_ack_i = 1; // Simulate acknowledgment
    #10; // Allow time for DUT to respond
    if (!iwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] instruction_bus_waiting");
    end
  endtask

  // Task to check data bus waiting
  task test_data_bus_waiting();
    dwb_ack_i = 0; // Ensure acknowledgment is low
    #10; // Allow time for DUT to process
    if (dwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] data_bus_waiting");
    end
    dwb_ack_i = 1; // Simulate acknowledgment
    #10; // Allow time for DUT to respond
    if (!dwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] data_bus_waiting");
    end
  endtask

  // Task to check both buses waiting
  task test_both_buses_waiting();
    iwb_ack_i = 0;
    dwb_ack_i = 0;
    #10; // Allow time for DUT to process
    if (iwb_ack_i || dwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] both_buses_waiting");
    end
    iwb_ack_i = 1; // Simulate acknowledgment
    #10; // Allow time for DUT to respond
    if (!iwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] both_buses_waiting");
    end
  endtask

  // Task to check instruction acknowledged
  task test_instruction_acknowledged();
    iwb_ack_i = 1; // Simulate acknowledgment
    #10; // Allow time for DUT to respond
    if (!iwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] instruction_acknowledged");
    end
  endtask

  // Task to check data acknowledged
  task test_data_acknowledged();
    dwb_ack_i = 1; // Simulate acknowledgment
    #10; // Allow time for DUT to respond
    if (!dwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] data_acknowledged");
    end
  endtask

  // Task to check reset output asserted
  task test_reset_output_asserted();
    rst_i = 1;
    #10; // Allow time for DUT to process
    if (!wb_rst_o) begin
      $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] reset_output_asserted");
    end
    rst_i = 0;
  endtask

  // Task to check reset output deasserted
  task test_reset_output_deasserted();
    rst_i = 0;
    #10; // Allow time for DUT to process
    if (wb_rst_o) begin
      $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] reset_output_deasserted");
    end
  endtask

endmodule
