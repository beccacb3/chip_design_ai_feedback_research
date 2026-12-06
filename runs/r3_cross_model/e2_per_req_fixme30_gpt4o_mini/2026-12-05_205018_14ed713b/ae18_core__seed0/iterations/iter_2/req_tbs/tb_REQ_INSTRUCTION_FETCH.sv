module tb_REQ_INSTRUCTION_FETCH;

  // Parameters for the DUT
  localparam ISIZ = 20;
  localparam DSIZ = 12;
  localparam WSIZ = 16;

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
    fetch_q3();
    fetch_q1();
    fetch_high_isr();
    fetch_low_isr();
    fetch_table_read();

    // If all tests pass
    $display("PASS: [REQ_INSTRUCTION_FETCH]");
    $finish;
  end

  // Task to simulate instruction fetch for fetch_q3
  task fetch_q3();
    // Setup expected values
    iwb_dat_i = 16'h1234; // Example instruction
    iwb_ack_i = 1; // Acknowledge the instruction fetch
    @(posedge clk_i);
    #1; // Allow time for DUT to process
    // Check if the address is correct
    if (iwb_adr_o !== 20'h00000) begin
      $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q3: Incorrect address");
    end
    // Allow time for data to be latched
    @(posedge clk_i);
    #1; // Allow time for DUT to process
    // Check if the fetched data is correct
    if (dut.rROMLAT !== 16'h1234) begin
      $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q3: Incorrect fetched data");
    end
    iwb_ack_i = 0; // Reset acknowledgment
  endtask

  // Task to simulate instruction fetch for fetch_q1
  task fetch_q1();
    // Setup expected values
    iwb_dat_i = 16'h5678; // Example instruction
    iwb_ack_i = 1; // Acknowledge the instruction fetch
    @(posedge clk_i);
    #1; // Allow time for DUT to process
    // Check if the address is correct
    if (iwb_adr_o !== 20'h00001) begin
      $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q1: Incorrect address");
    end
    // Allow time for data to be latched
    @(posedge clk_i);
    #1; // Allow time for DUT to process
    // Check if the fetched data is correct
    if (dut.rROMLAT !== 16'h5678) begin
      $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q1: Incorrect fetched data");
    end
    iwb_ack_i = 0; // Reset acknowledgment
  endtask

  // Task to simulate instruction fetch for fetch_high_isr
  task fetch_high_isr();
    // Setup expected values
    int_i = 2'b01; // Trigger high ISR
    @(posedge clk_i);
    #1; // Allow time for DUT to process
    // Check if the address is correct for high ISR
    if (iwb_adr_o !== 20'h00002) begin
      $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_high_isr: Incorrect address");
    end
    // Allow time for data to be latched
    @(posedge clk_i);
    #1; // Allow time for DUT to process
    // Check if the fetched data is correct
    if (dut.rROMLAT !== 16'h9ABC) begin
      $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_high_isr: Incorrect fetched data");
    end
    int_i = 0; // Reset interrupt
  endtask

  // Task to simulate instruction fetch for fetch_low_isr
  task fetch_low_isr();
    // Setup expected values
    int_i = 2'b10; // Trigger low ISR
    @(posedge clk_i);
    #1; // Allow time for DUT to process
    // Check if the address is correct for low ISR
    if (iwb_adr_o !== 20'h00003) begin
      $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_low_isr: Incorrect address");
    end
    // Allow time for data to be latched
    @(posedge clk_i);
    #1; // Allow time for DUT to process
    // Check if the fetched data is correct
    if (dut.rROMLAT !== 16'hDEF0) begin
      $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_low_isr: Incorrect fetched data");
    end
    int_i = 0; // Reset interrupt
  endtask

  // Task to simulate instruction fetch for fetch_table_read
  task fetch_table_read();
    // Setup expected values
    iwb_dat_i = 16'hABCD; // Example instruction
    iwb_ack_i = 1; // Acknowledge the instruction fetch
    @(posedge clk_i);
    #1; // Allow time for DUT to process
    // Check if the address is correct for table read
    if (iwb_adr_o !== 20'h00004) begin
      $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_table_read: Incorrect address");
    end
    // Allow time for data to be latched
    @(posedge clk_i);
    #1; // Allow time for DUT to process
    // Check if the fetched data is correct
    if (dut.rROMLAT !== 16'hABCD) begin
      $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_table_read: Incorrect fetched data");
    end
    iwb_ack_i = 0; // Reset acknowledgment
  endtask

endmodule
