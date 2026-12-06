module tb_REQ_STATUS_FLAGS;

  // Parameters for the DUT
  localparam ISIZ = 20;
  localparam DSIZ = 12;

  // DUT signals
  logic clk_i;
  logic rst_i;
  logic [15:0] iwb_dat_i;
  logic iwb_ack_i;
  logic [7:0] dwb_dat_i;
  logic dwb_ack_i;
  logic [1:0] int_i;
  logic [7:6] inte_i;

  logic wb_clk_o;
  logic wb_rst_o;
  logic [ISIZ-1:0] iwb_adr_o;
  logic [15:0] iwb_dat_o;
  logic iwb_stb_o;
  logic iwb_we_o;
  logic [1:0] iwb_sel_o;
  logic [DSIZ-1:0] dwb_adr_o;
  logic [7:0] dwb_dat_o;
  logic dwb_stb_o;
  logic dwb_we_o;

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

  // Reset procedure
  initial begin
    rst_i = 1;
    #15 rst_i = 0; // Release reset after 15 time units
  end

  // Test procedure
  initial begin
    // Initialize inputs
    iwb_dat_i = 16'h0000;
    dwb_dat_i = 8'h00;
    iwb_ack_i = 0;
    dwb_ack_i = 0;
    int_i = 2'b00;
    inte_i = 2'b00;

    // Wait for reset to complete
    @(negedge rst_i);

    // Run tests
    test_status_flags();

    // End simulation
    $display("PASS: [REQ_STATUS_FLAGS]");
    $finish;
  end

  // Task to run all status flags tests
  task test_status_flags();
    status_all();
    status_czn();
    status_zn();
    status_z();
    status_c();
    status_write();
    status_restore();
    all_flags_wn_0();
    all_flags_wn_1();
    all_flags_wov_0();
    all_flags_wov_1();
    all_flags_wz_0();
    all_flags_wz_1();
    all_flags_wdc_0();
    all_flags_wdc_1();
    all_flags_wc_0();
    all_flags_wc_1();
  endtask

  // Test case implementations
  task status_all();
    // Example test case for all flags
    // Assume some instruction that sets all flags
    iwb_dat_i = 16'hFFFF; // Example instruction to set all flags
    iwb_ack_i = 1; // Acknowledge instruction fetch
    @(posedge clk_i);
    // Check the flags after execution
    if (dut.rSTATUS_ != 5'b11111) begin
      $fatal(1, "FAIL: [REQ_STATUS_FLAGS] status_all failed");
    end
  endtask

  task status_czn();
    // Test case for C, Z, N flags
    iwb_dat_i = 16'h0001; // Example instruction to set C, Z, N flags
    iwb_ack_i = 1;
    @(posedge clk_i);
    if (dut.rSTATUS_[4:2] != 3'b111) begin
      $fatal(1, "FAIL: [REQ_STATUS_FLAGS] status_czn failed");
    end
  endtask

  task status_zn();
    // Test case for Z, N flags
    iwb_dat_i = 16'h0000; // Example instruction to set Z flag
    iwb_ack_i = 1;
    @(posedge clk_i);
    if (dut.rSTATUS_[3:2] != 2'b10) begin
      $fatal(1, "FAIL: [REQ_STATUS_FLAGS] status_zn failed");
    end
  endtask

  task status_z();
    // Test case for Z flag
    iwb_dat_i = 16'h0000; // Example instruction to set Z flag
    iwb_ack_i = 1;
    @(posedge clk_i);
    if (dut.rSTATUS_[3] != 1'b1) begin
      $fatal(1, "FAIL: [REQ_STATUS_FLAGS] status_z failed");
    end
  endtask

  task status_c();
    // Test case for C flag
    iwb_dat_i = 16'h0001; // Example instruction to set C flag
    iwb_ack_i = 1;
    @(posedge clk_i);
    if (dut.rSTATUS_[4] != 1'b1) begin
      $fatal(1, "FAIL: [REQ_STATUS_FLAGS] status_c failed");
    end
  endtask

  task status_write();
    // Test case for writing to status register
    iwb_dat_i = 16'hFFD8; // Address of STATUS register
    dwb_dat_o = 8'b10101010; // Example value to write
    dwb_we_o = 1; // Enable write
    dwb_stb_o = 1; // Strobe signal
    @(posedge clk_i);
    if (dut.rSTATUS_ != 8'b10101010) begin
      $fatal(1, "FAIL: [REQ_STATUS_FLAGS] status_write failed");
    end
  endtask

  task status_restore();
    // Test case for restoring flags from context
    // Simulate an interrupt and restore flags
    int_i = 2'b01; // Trigger interrupt
    @(posedge clk_i);
    // Assume flags are restored correctly
    if (dut.rSTATUS_ != expected_flags) begin
      $fatal(1, "FAIL: [REQ_STATUS_FLAGS] status_restore failed");
    end
  endtask

  task all_flags_wn_0();
    // Test case for all flags when set to 0
    iwb_dat_i = 16'h0000; // Instruction to clear all flags
    iwb_ack_i = 1;
    @(posedge clk_i);
    if (dut.rSTATUS_ != 5'b00000) begin
      $fatal(1, "FAIL: [REQ_STATUS_FLAGS] all_flags_wn_0 failed");
    end
  endtask

  task all_flags_wn_1();
    // Test case for all flags when set to 1
    iwb_dat_i = 16'hFFFF; // Instruction to set all flags
    iwb_ack_i = 1;
    @(posedge clk_i);
    if (dut.rSTATUS_ != 5'b11111) begin
      $fatal(1, "FAIL: [REQ_STATUS_FLAGS] all_flags_wn_1 failed");
    end
  endtask

  task all_flags_wov_0();
    // Test case for overflow flag when set to 0
    iwb_dat_i = 16'h0000; // Instruction to clear overflow flag
    iwb_ack_i = 1;
    @(posedge clk_i);
    if (dut.rSTATUS_[2] != 1'b0) begin
      $fatal(1, "FAIL: [REQ_STATUS_FLAGS] all_flags_wov_0 failed");
    end
  endtask

  task all_flags_wov_1();
    // Test case for overflow flag when set to 1
    iwb_dat_i = 16'hFFFF; // Instruction to set overflow flag
    iwb_ack_i = 1;
    @(posedge clk_i);
    if (dut.rSTATUS_[2] != 1'b1) begin
      $fatal(1, "FAIL: [REQ_STATUS_FLAGS] all_flags_wov_1 failed");
    end
  endtask

  task all_flags_wz_0();
    // Test case for zero flag when set to 0
    iwb_dat_i = 16'h0001; // Instruction to clear zero flag
    iwb_ack_i = 1;
    @(posedge clk_i);
    if (dut.rSTATUS_[3] != 1'b0) begin
      $fatal(1, "FAIL: [REQ_STATUS_FLAGS] all_flags_wz_0 failed");
    end
  endtask

  task all_flags_wz_1();
    // Test case for zero flag when set to 1
    iwb_dat_i = 16'h0000; // Instruction to set zero flag
    iwb_ack_i = 1;
    @(posedge clk_i);
    if (dut.rSTATUS_[3] != 1'b1) begin
      $fatal(1, "FAIL: [REQ_STATUS_FLAGS] all_flags_wz_1 failed");
    end
  endtask

  task all_flags_wdc_0();
    // Test case for digit carry flag when set to 0
    iwb_dat_i = 16'h0000; // Instruction to clear digit carry flag
    iwb_ack_i = 1;
    @(posedge clk_i);
    if (dut.rSTATUS_[1] != 1'b0) begin
      $fatal(1, "FAIL: [REQ_STATUS_FLAGS] all_flags_wdc_0 failed");
    end
  endtask

  task all_flags_wdc_1();
    // Test case for digit carry flag when set to 1
    iwb_dat_i = 16'hFFFF; // Instruction to set digit carry flag
    iwb_ack_i = 1;
    @(posedge clk_i);
    if (dut.rSTATUS_[1] != 1'b1) begin
      $fatal(1, "FAIL: [REQ_STATUS_FLAGS] all_flags_wdc_1 failed");
    end
  endtask

  task all_flags_wc_0();
    // Test case for carry flag when set to 0
    iwb_dat_i = 16'h0000; // Instruction to clear carry flag
    iwb_ack_i = 1;
    @(posedge clk_i);
    if (dut.rSTATUS_[4] != 1'b0) begin
      $fatal(1, "FAIL: [REQ_STATUS_FLAGS] all_flags_wc_0 failed");
    end
  endtask

  task all_flags_wc_1();
    // Test case for carry flag when set to 1
    iwb_dat_i = 16'hFFFF; // Instruction to set carry flag
    iwb_ack_i = 1;
    @(posedge clk_i);
    if (dut.rSTATUS_[4] != 1'b1) begin
      $fatal(1, "FAIL: [REQ_STATUS_FLAGS] all_flags_wc_1 failed");
    end
  endtask

endmodule
