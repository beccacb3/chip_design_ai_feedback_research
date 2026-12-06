module tb_REQ_STATUS_FLAGS;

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
    #10;
    rst_i = 0;
    #10;
  end

  // Test cases
  initial begin
    // Initialize inputs
    iwb_dat_i = 16'h0000;
    iwb_ack_i = 0;
    dwb_dat_i = 8'h00;
    dwb_ack_i = 0;
    int_i = 2'b00;
    inte_i = 2'b00;

    // Run tests
    test_status_all();
    test_status_czn();
    test_status_zn();
    test_status_z();
    test_status_c();
    test_status_write();
    test_status_restore();
    test_all_flags_wn_0();
    test_all_flags_wn_1();
    test_all_flags_wov_0();
    test_all_flags_wov_1();
    test_all_flags_wz_0();
    test_all_flags_wz_1();
    test_all_flags_wdc_0();
    test_all_flags_wdc_1();
    test_all_flags_wc_0();
    test_all_flags_wc_1();

    $display("PASS: [REQ_STATUS_FLAGS]");
    $finish;
  end

  // Task to check status flags
  task check_status_flags(input logic expected_n, expected_ov, expected_z, expected_dc, expected_c);
    // Wait for a clock cycle to ensure DUT has settled
    @(posedge clk_i);
    if (dut.rSTATUS_[3] !== expected_n) 
      $fatal(1, "FAIL: [REQ_STATUS_FLAGS] N flag mismatch");
    if (dut.rSTATUS_[2] !== expected_ov) 
      $fatal(1, "FAIL: [REQ_STATUS_FLAGS] OV flag mismatch");
    if (dut.rSTATUS_[1] !== expected_z) 
      $fatal(1, "FAIL: [REQ_STATUS_FLAGS] Z flag mismatch");
    if (dut.rSTATUS_[0] !== expected_dc) 
      $fatal(1, "FAIL: [REQ_STATUS_FLAGS] DC flag mismatch");
    if (dut.rC !== expected_c) 
      $fatal(1, "FAIL: [REQ_STATUS_FLAGS] C flag mismatch");
  endtask

  // Test cases implementation
  task test_status_all();
    // Set up conditions to trigger all flags
    // Example operation that sets all flags
    iwb_dat_i = 16'hFFFF; // Example instruction that sets all flags
    iwb_ack_i = 1;
    @(posedge clk_i);
    check_status_flags(1, 1, 1, 1, 1); // Expected values
  endtask

  task test_status_czn();
    // Set up conditions for CZN flags
    iwb_dat_i = 16'h0001; // Example instruction that sets C, Z, N flags
    iwb_ack_i = 1;
    @(posedge clk_i);
    check_status_flags(0, 0, 1, 0, 0); // Expected values
  endtask

  task test_status_zn();
    // Set up conditions for ZN flags
    iwb_dat_i = 16'h0000; // Example instruction that sets Z flag
    iwb_ack_i = 1;
    @(posedge clk_i);
    check_status_flags(0, 0, 1, 0, 0); // Expected values
  endtask

  task test_status_z();
    // Set up conditions for Z flag
    iwb_dat_i = 16'h0000; // Example instruction that sets Z flag
    iwb_ack_i = 1;
    @(posedge clk_i);
    check_status_flags(0, 0, 1, 0, 0); // Expected values
  endtask

  task test_status_c();
    // Set up conditions for C flag
    iwb_dat_i = 16'h0002; // Example instruction that sets C flag
    iwb_ack_i = 1;
    @(posedge clk_i);
    check_status_flags(0, 0, 0, 0, 1); // Expected values
  endtask

  task test_status_write();
    // Write to status register directly
    iwb_dat_i = 16'hFFD8; // Address of STATUS register
    dwb_dat_i = 8'b00000001; // Write value to set flags
    dwb_ack_i = 1;
    @(posedge clk_i);
    check_status_flags(1, 0, 0, 0, 0); // Expected values
  endtask

  task test_status_restore();
    // Simulate interrupt and restore flags
    int_i = 2'b01; // Trigger interrupt
    @(posedge clk_i);
    check_status_flags(0, 0, 0, 0, 0); // Expected values after restore
  endtask

  task test_all_flags_wn_0();
    // Test all flags written to 0
    iwb_dat_i = 16'hFFD8; // Address of STATUS register
    dwb_dat_i = 8'b00000000; // Write value to clear flags
    dwb_ack_i = 1;
    @(posedge clk_i);
    check_status_flags(0, 0, 0, 0, 0); // Expected values
  endtask

  task test_all_flags_wn_1();
    // Test all flags written to 1
    iwb_dat_i = 16'hFFD8; // Address of STATUS register
    dwb_dat_i = 8'b11111111; // Write value to set all flags
    dwb_ack_i = 1;
    @(posedge clk_i);
    check_status_flags(1, 1, 1, 1, 1); // Expected values
  endtask

  task test_all_flags_wov_0();
    // Test OV flag written to 0
    iwb_dat_i = 16'hFFD8; // Address of STATUS register
    dwb_dat_i = 8'b01111111; // Write value to clear OV flag
    dwb_ack_i = 1;
    @(posedge clk_i);
    check_status_flags(0, 0, 1, 0, 0); // Expected values
  endtask

  task test_all_flags_wov_1();
    // Test OV flag written to 1
    iwb_dat_i = 16'hFFD8; // Address of STATUS register
    dwb_dat_i = 8'b11111111; // Write value to set OV flag
    dwb_ack_i = 1;
    @(posedge clk_i);
    check_status_flags(0, 1, 1, 0, 0); // Expected values
  endtask

  task test_all_flags_wz_0();
    // Test Z flag written to 0
    iwb_dat_i = 16'hFFD8; // Address of STATUS register
    dwb_dat_i = 8'b10111111; // Write value to clear Z flag
    dwb_ack_i = 1;
    @(posedge clk_i);
    check_status_flags(0, 0, 0, 0, 0); // Expected values
  endtask

  task test_all_flags_wz_1();
    // Test Z flag written to 1
    iwb_dat_i = 16'hFFD8; // Address of STATUS register
    dwb_dat_i = 8'b11111111; // Write value to set Z flag
    dwb_ack_i = 1;
    @(posedge clk_i);
    check_status_flags(0, 0, 1, 0, 0); // Expected values
  endtask

  task test_all_flags_wdc_0();
    // Test DC flag written to 0
    iwb_dat_i = 16'hFFD8; // Address of STATUS register
    dwb_dat_i = 8'b11111110; // Write value to clear DC flag
    dwb_ack_i = 1;
    @(posedge clk_i);
    check_status_flags(0, 0, 0, 0, 0); // Expected values
  endtask

  task test_all_flags_wdc_1();
    // Test DC flag written to 1
    iwb_dat_i = 16'hFFD8; // Address of STATUS register
    dwb_dat_i = 8'b11111111; // Write value to set DC flag
    dwb_ack_i = 1;
    @(posedge clk_i);
    check_status_flags(0, 0, 0, 1, 0); // Expected values
  endtask

  task test_all_flags_wc_0();
    // Test C flag written to 0
    iwb_dat_i = 16'hFFD8; // Address of STATUS register
    dwb_dat_i = 8'b11111101; // Write value to clear C flag
    dwb_ack_i = 1;
    @(posedge clk_i);
    check_status_flags(0, 0, 0, 0, 0); // Expected values
  endtask

  task test_all_flags_wc_1();
    // Test C flag written to 1
    iwb_dat_i = 16'hFFD8; // Address of STATUS register
    dwb_dat_i = 8'b11111111; // Write value to set C flag
    dwb_ack_i = 1;
    @(posedge clk_i);
    check_status_flags(0, 0, 0, 0, 1); // Expected values
  endtask

endmodule
