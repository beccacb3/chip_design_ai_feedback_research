module tb_REQ_WISHBONE_SYNC;

  // Parameters for the DUT
  localparam ISIZ = 20;
  localparam DSIZ = 12;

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
    bus_synced();
    instruction_bus_waiting();
    data_bus_waiting();
    both_buses_waiting();
    instruction_acknowledged();
    data_acknowledged();
    reset_output_asserted();
    reset_output_deasserted();

    // If all checks pass
    $display("PASS: [REQ_WISHBONE_SYNC]");
    $finish;
  end

  // Task to check bus synchronization
  task bus_synced();
    @(posedge clk_i);
    if (wb_clk_o !== clk_i) begin
      $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] wb_clk_o not synchronized with clk_i");
    end
  endtask

  // Task to check instruction bus waiting
  task instruction_bus_waiting();
    @(posedge clk_i);
    iwb_ack_i = 0; // Ensure acknowledgment is initially low
    iwb_stb_o = 1; // Assert strobe signal
    @(posedge clk_i); // Wait for next clock edge
    if (iwb_stb_o && !iwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] Instruction bus is waiting for acknowledgment");
    end
    iwb_stb_o = 0; // Deassert strobe signal
  endtask

  // Task to check data bus waiting
  task data_bus_waiting();
    @(posedge clk_i);
    dwb_ack_i = 0; // Ensure acknowledgment is initially low
    dwb_stb_o = 1; // Assert strobe signal
    @(posedge clk_i); // Wait for next clock edge
    if (dwb_stb_o && !dwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] Data bus is waiting for acknowledgment");
    end
    dwb_stb_o = 0; // Deassert strobe signal
  endtask

  // Task to check both buses waiting
  task both_buses_waiting();
    @(posedge clk_i);
    iwb_stb_o = 1; // Assert instruction strobe
    dwb_stb_o = 1; // Assert data strobe
    @(posedge clk_i); // Wait for next clock edge
    if (iwb_stb_o && !iwb_ack_i && dwb_stb_o && !dwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] Both buses are waiting for acknowledgment");
    end
    iwb_stb_o = 0; // Deassert instruction strobe
    dwb_stb_o = 0; // Deassert data strobe
  endtask

  // Task to check instruction acknowledged
  task instruction_acknowledged();
    @(posedge clk_i);
    iwb_stb_o = 1; // Assert strobe signal
    iwb_ack_i = 1; // Simulate acknowledgment
    @(posedge clk_i); // Wait for next clock edge
    if (!iwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] Instruction bus acknowledgment not received");
    end
    iwb_stb_o = 0; // Deassert strobe signal
  endtask

  // Task to check data acknowledged
  task data_acknowledged();
    @(posedge clk_i);
    dwb_stb_o = 1; // Assert strobe signal
    dwb_ack_i = 1; // Simulate acknowledgment
    @(posedge clk_i); // Wait for next clock edge
    if (!dwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] Data bus acknowledgment not received");
    end
    dwb_stb_o = 0; // Deassert strobe signal
  endtask

  // Task to check reset output asserted
  task reset_output_asserted();
    rst_i = 1;
    @(posedge clk_i);
    #1; // Allow time for DUT to respond
    if (wb_rst_o !== 1) begin
      $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] Reset output not asserted");
    end
  endtask

  // Task to check reset output deasserted
  task reset_output_deasserted();
    rst_i = 0;
    @(posedge clk_i);
    #1; // Allow time for DUT to respond
    if (wb_rst_o !== 0) begin
      $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] Reset output not deasserted");
    end
  endtask

endmodule
