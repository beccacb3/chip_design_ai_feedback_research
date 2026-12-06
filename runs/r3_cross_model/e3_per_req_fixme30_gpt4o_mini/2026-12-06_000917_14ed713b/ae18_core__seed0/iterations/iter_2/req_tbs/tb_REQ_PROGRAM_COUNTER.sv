module tb_REQ_PROGRAM_COUNTER;

  // Parameters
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
    test_pc_increment();
    test_pc_return();
    test_pc_near_branch();
    test_pc_far_branch();
    test_pc_reset();
    test_pc_isrh();
    test_pc_isrl();
    test_pc_bcc();
    test_pc_write_pcl();

    // If all tests pass
    $display("PASS: [REQ_PROGRAM_COUNTER]");
    $finish;
  end

  // Task to test PC increment
  task test_pc_increment();
    // Setup instruction for increment
    iwb_dat_i = {4'b0000, 12'b000000000001}; // Example instruction for increment
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    iwb_ack_i = 0; // Deassert acknowledgment
    #10; // Wait for another clock cycle to sample output
    if (iwb_adr_o !== 20'h0001) begin
      $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC increment failed");
    end
  endtask

  // Task to test PC return
  task test_pc_return();
    // Setup instruction for return
    iwb_dat_i = {4'b0001, 12'b000000000010}; // Example instruction for return
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    iwb_ack_i = 0; // Deassert acknowledgment
    #10; // Wait for another clock cycle to sample output
    if (iwb_adr_o !== 20'h0002) begin
      $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC return failed");
    end
  endtask

  // Task to test PC near branch
  task test_pc_near_branch();
    // Setup instruction for near branch
    iwb_dat_i = {4'b0010, 12'b000000000011}; // Example instruction for near branch
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    iwb_ack_i = 0; // Deassert acknowledgment
    #10; // Wait for another clock cycle to sample output
    if (iwb_adr_o !== 20'h0003) begin
      $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC near branch failed");
    end
  endtask

  // Task to test PC far branch
  task test_pc_far_branch();
    // Setup instruction for far branch
    iwb_dat_i = {4'b0011, 12'b000000000100}; // Example instruction for far branch
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    iwb_ack_i = 0; // Deassert acknowledgment
    #10; // Wait for another clock cycle to sample output
    if (iwb_adr_o !== 20'h0004) begin
      $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC far branch failed");
    end
  endtask

  // Task to test PC reset
  task test_pc_reset();
    // Trigger reset
    rst_i = 1;
    #10;
    rst_i = 0;
    #10; // Wait for a clock cycle to sample output
    if (iwb_adr_o !== 20'h0000) begin
      $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC reset failed");
    end
  endtask

  // Task to test PC ISR high
  task test_pc_isrh();
    // Setup instruction for ISR high
    iwb_dat_i = {4'b0100, 12'b000000000101}; // Example instruction for ISR high
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    iwb_ack_i = 0; // Deassert acknowledgment
    #10; // Wait for another clock cycle to sample output
    if (iwb_adr_o !== 20'h0005) begin
      $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC ISR high failed");
    end
  endtask

  // Task to test PC ISR low
  task test_pc_isrl();
    // Setup instruction for ISR low
    iwb_dat_i = {4'b0101, 12'b000000000110}; // Example instruction for ISR low
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    iwb_ack_i = 0; // Deassert acknowledgment
    #10; // Wait for another clock cycle to sample output
    if (iwb_adr_o !== 20'h0006) begin
      $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC ISR low failed");
    end
  endtask

  // Task to test PC branch condition code
  task test_pc_bcc();
    // Setup instruction for branch condition code
    iwb_dat_i = {4'b0110, 12'b000000000111}; // Example instruction for BCC
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    iwb_ack_i = 0; // Deassert acknowledgment
    #10; // Wait for another clock cycle to sample output
    if (iwb_adr_o !== 20'h0007) begin
      $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC BCC failed");
    end
  endtask

  // Task to test PC write PCL
  task test_pc_write_pcl();
    // Setup instruction for writing to PCL
    iwb_dat_i = {4'b0111, 12'b000000001000}; // Example instruction for write PCL
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    iwb_ack_i = 0; // Deassert acknowledgment
    #10; // Wait for another clock cycle to sample output
    if (iwb_adr_o !== 20'h0008) begin
      $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC write PCL failed");
    end
  endtask

endmodule
