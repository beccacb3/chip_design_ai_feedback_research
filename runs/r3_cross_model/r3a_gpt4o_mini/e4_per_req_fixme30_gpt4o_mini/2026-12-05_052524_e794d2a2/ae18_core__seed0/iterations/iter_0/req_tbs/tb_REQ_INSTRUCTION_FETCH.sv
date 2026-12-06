module tb_REQ_INSTRUCTION_FETCH;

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

  // Test procedure
  initial begin
    // Initialize signals
    rst_i = 1;
    iwb_dat_i = 16'h0000;
    iwb_ack_i = 0;
    dwb_ack_i = 0;
    int_i = 2'b00;
    inte_i = 2'b00;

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
  task fetch_q3;
    begin
      // Set up expected values
      iwb_ack_i = 1; // Simulate acknowledgment from instruction memory
      iwb_dat_i = 16'hA5A5; // Example instruction data

      // Drive address for fetch
      @(posedge clk_i);
      // Assuming the DUT drives the address based on internal logic
      // Wait for the DUT to process
      @(posedge clk_i);
      if (iwb_adr_o !== 20'h00003) // Check if the address is as expected
        $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q3 address mismatch");

      // Check if data is latched correctly
      @(posedge clk_i);
      if (dut.rROMLAT !== 16'hA5A5) // Assuming rROMLAT is accessible for checking
        $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q3 data mismatch");

      // Reset signals
      iwb_ack_i = 0;
    end
  endtask

  // Task to simulate instruction fetch for fetch_q1
  task fetch_q1;
    begin
      // Set up expected values
      iwb_ack_i = 1; // Simulate acknowledgment from instruction memory
      iwb_dat_i = 16'h5A5A; // Example instruction data

      // Drive address for fetch
      @(posedge clk_i);
      // Assuming the DUT drives the address based on internal logic
      // Wait for the DUT to process
      @(posedge clk_i);
      if (iwb_adr_o !== 20'h00001) // Check if the address is as expected
        $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q1 address mismatch");

      // Check if data is latched correctly
      @(posedge clk_i);
      if (dut.rROMLAT !== 16'h5A5A) // Assuming rROMLAT is accessible for checking
        $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q1 data mismatch");

      // Reset signals
      iwb_ack_i = 0;
    end
  endtask

  // Task to simulate instruction fetch for fetch_high_isr
  task fetch_high_isr;
    begin
      // Set up expected values
      iwb_ack_i = 1; // Simulate acknowledgment from instruction memory
      iwb_dat_i = 16'hFFFF; // Example instruction data for high ISR

      // Drive address for fetch
      @(posedge clk_i);
      // Assuming the DUT drives the address based on internal logic
      // Wait for the DUT to process
      @(posedge clk_i);
      if (iwb_adr_o !== 20'h00002) // Check if the address is as expected
        $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_high_isr address mismatch");

      // Check if data is latched correctly
      @(posedge clk_i);
      if (dut.rROMLAT !== 16'hFFFF) // Assuming rROMLAT is accessible for checking
        $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_high_isr data mismatch");

      // Reset signals
      iwb_ack_i = 0;
    end
  endtask

  // Task to simulate instruction fetch for fetch_low_isr
  task fetch_low_isr;
    begin
      // Set up expected values
      iwb_ack_i = 1; // Simulate acknowledgment from instruction memory
      iwb_dat_i = 16'h0001; // Example instruction data for low ISR

      // Drive address for fetch
      @(posedge clk_i);
      // Assuming the DUT drives the address based on internal logic
      // Wait for the DUT to process
      @(posedge clk_i);
      if (iwb_adr_o !== 20'h00004) // Check if the address is as expected
        $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_low_isr address mismatch");

      // Check if data is latched correctly
      @(posedge clk_i);
      if (dut.rROMLAT !== 16'h0001) // Assuming rROMLAT is accessible for checking
        $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_low_isr data mismatch");

      // Reset signals
      iwb_ack_i = 0;
    end
  endtask

  // Task to simulate instruction fetch for fetch_table_read
  task fetch_table_read;
    begin
      // Set up expected values
      iwb_ack_i = 1; // Simulate acknowledgment from instruction memory
      iwb_dat_i = 16'h1234; // Example instruction data for table read

      // Drive address for fetch
      @(posedge clk_i);
      // Assuming the DUT drives the address based on internal logic
      // Wait for the DUT to process
      @(posedge clk_i);
      if (iwb_adr_o !== 20'h00005) // Check if the address is as expected
        $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_table_read address mismatch");

      // Check if data is latched correctly
      @(posedge clk_i);
      if (dut.rROMLAT !== 16'h1234) // Assuming rROMLAT is accessible for checking
        $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_table_read data mismatch");

      // Reset signals
      iwb_ack_i = 0;
    end
  endtask

endmodule
