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
    #10 rst_i = 0; // Release reset after 10 time units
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

    // Wait for reset to settle
    @(negedge rst_i);

    // Execute a known instruction to initialize flags
    initialize_flags();

    // Run tests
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

    // If all tests pass
    $display("PASS: [REQ_STATUS_FLAGS]");
    $finish;
  end

  // Task to initialize flags
  task initialize_flags();
    // Simulate an operation that sets the flags to a known state
    iwb_dat_i = 16'h0001; // Example instruction to set flags
    iwb_ack_i = 1; // Acknowledge the instruction
    #10; // Wait for a clock cycle
    iwb_ack_i = 0; // De-assert acknowledgment
    #10; // Wait for the DUT to process the instruction
  endtask

  // Task to check status flags
  task check_status_flags(input logic [4:0] expected_flags);
    logic [4:0] actual_flags;

    // Read the status flags from the DUT
    actual_flags = dut.rSTATUS_; // Assuming rSTATUS_ is the status register in DUT

    // Check if actual flags match expected flags
    if (actual_flags !== expected_flags) begin
      $fatal(1, "FAIL: [REQ_STATUS_FLAGS] Status flags mismatch. Expected: %b, Actual: %b", expected_flags, actual_flags);
    end
  endtask

  // Test cases implementation
  task status_all();
    // Simulate operations that should set all flags
    check_status_flags(5'b11111); // Assuming all flags set
  endtask

  task status_czn();
    // Simulate operation that sets C, Z, N flags
    check_status_flags(5'b10100); // Example expected flags
  endtask

  task status_zn();
    // Simulate operation that sets Z, N flags
    check_status_flags(5'b00110); // Example expected flags
  endtask

  task status_z();
    // Simulate operation that sets Z flag
    check_status_flags(5'b00010); // Example expected flags
  endtask

  task status_c();
    // Simulate operation that sets C flag
    check_status_flags(5'b10000); // Example expected flags
  endtask

  task status_write();
    // Simulate writing to the status register
    check_status_flags(5'b00001); // Example expected flags
  endtask

  task status_restore();
    // Simulate restoring flags from context
    check_status_flags(5'b00011); // Example expected flags
  endtask

  task all_flags_wn_0();
    // Simulate operation where all flags are written to 0
    check_status_flags(5'b00000); // Example expected flags
  endtask

  task all_flags_wn_1();
    // Simulate operation where all flags are written to 1
    check_status_flags(5'b11111); // Example expected flags
  endtask

  task all_flags_wov_0();
    // Simulate operation where overflow flag is written to 0
    check_status_flags(5'b01111); // Example expected flags
  endtask

  task all_flags_wov_1();
    // Simulate operation where overflow flag is written to 1
    check_status_flags(5'b11111); // Example expected flags
  endtask

  task all_flags_wz_0();
    // Simulate operation where zero flag is written to 0
    check_status_flags(5'b11101); // Example expected flags
  endtask

  task all_flags_wz_1();
    // Simulate operation where zero flag is written to 1
    check_status_flags(5'b11111); // Example expected flags
  endtask

  task all_flags_wdc_0();
    // Simulate operation where digit carry flag is written to 0
    check_status_flags(5'b11110); // Example expected flags
  endtask

  task all_flags_wdc_1();
    // Simulate operation where digit carry flag is written to 1
    check_status_flags(5'b11111); // Example expected flags
  endtask

  task all_flags_wc_0();
    // Simulate operation where carry flag is written to 0
    check_status_flags(5'b01111); // Example expected flags
  endtask

  task all_flags_wc_1();
    // Simulate operation where carry flag is written to 1
    check_status_flags(5'b11111); // Example expected flags
  endtask

endmodule
