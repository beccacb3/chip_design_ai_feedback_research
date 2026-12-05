module tb_REQ_PROGRAM_COUNTER;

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
    iwb_ack_i = 0;
    dwb_ack_i = 0;
    int_i = 0;
    inte_i = 0;

    // Release reset
    #10 rst_i = 0;

    // Test cases
    test_pc_increment();
    test_pc_return();
    test_pc_near_branch();
    test_pc_far_branch();
    test_pc_reset();
    test_pc_isrh();
    test_pc_isrl();
    test_pc_bcc();
    test_pc_write_pcl();

    // End of tests
    $display("PASS: [REQ_PROGRAM_COUNTER]");
    $finish;
  end

  // Task to test PC increment
  task test_pc_increment();
    // Setup instruction for increment
    iwb_dat_i = 16'h0001; // Correct opcode for increment
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    iwb_ack_i = 0; // De-assert acknowledgment
    #10; // Wait for another clock cycle to allow PC update
    if (iwb_adr_o !== 1) begin
      $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC increment failed");
    end
  endtask

  // Task to test PC return
  task test_pc_return();
    // Simulate a call to set return address
    iwb_dat_i = 16'h0002; // Correct opcode for call
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    iwb_ack_i = 0; // De-assert acknowledgment
    #10; // Wait for another clock cycle to allow PC update

    // Now test return
    iwb_dat_i = 16'h0003; // Correct opcode for return
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    iwb_ack_i = 0; // De-assert acknowledgment
    #10; // Wait for another clock cycle to allow PC update
    if (iwb_adr_o !== 0) begin // Assuming return goes back to address 0
      $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC return failed");
    end
  endtask

  // Task to test PC near branch
  task test_pc_near_branch();
    // Setup instruction for near branch
    iwb_dat_i = 16'h0004; // Correct opcode for near branch
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    iwb_ack_i = 0; // De-assert acknowledgment
    #10; // Wait for another clock cycle to allow PC update
    if (iwb_adr_o !== 4) begin // Assuming branch to address 4
      $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC near branch failed");
    end
  endtask

  // Task to test PC far branch
  task test_pc_far_branch();
    // Setup instruction for far branch
    iwb_dat_i = 16'h0005; // Correct opcode for far branch
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    iwb_ack_i = 0; // De-assert acknowledgment
    #10; // Wait for another clock cycle to allow PC update
    if (iwb_adr_o !== 8) begin // Assuming branch to address 8
      $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC far branch failed");
    end
  endtask

  // Task to test PC reset
  task test_pc_reset();
    // Trigger reset
    rst_i = 1;
    #10;
    rst_i = 0;
    #10; // Wait for a clock cycle
    if (iwb_adr_o !== 0) begin // Assuming reset sets PC to 0
      $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC reset failed");
    end
  endtask

  // Task to test PC ISR high
  task test_pc_isrh();
    // Setup instruction for ISR high
    iwb_dat_i = 16'h0006; // Correct opcode for ISR high
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    iwb_ack_i = 0; // De-assert acknowledgment
    #10; // Wait for another clock cycle to allow PC update
    if (iwb_adr_o !== 12) begin // Assuming ISR high goes to address 12
      $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC ISR high failed");
    end
  endtask

  // Task to test PC ISR low
  task test_pc_isrl();
    // Setup instruction for ISR low
    iwb_dat_i = 16'h0007; // Correct opcode for ISR low
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    iwb_ack_i = 0; // De-assert acknowledgment
    #10; // Wait for another clock cycle to allow PC update
    if (iwb_adr_o !== 16) begin // Assuming ISR low goes to address 16
      $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC ISR low failed");
    end
  endtask

  // Task to test PC branch condition code
  task test_pc_bcc();
    // Setup instruction for branch condition code
    iwb_dat_i = 16'h0008; // Correct opcode for branch condition
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    iwb_ack_i = 0; // De-assert acknowledgment
    #10; // Wait for another clock cycle to allow PC update
    if (iwb_adr_o !== 20) begin // Assuming branch condition goes to address 20
      $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC branch condition failed");
    end
  endtask

  // Task to test PC write PCL
  task test_pc_write_pcl();
    // Setup instruction for writing to PCL
    iwb_dat_i = 16'h0009; // Correct opcode for writing to PCL
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    iwb_ack_i = 0; // De-assert acknowledgment
    #10; // Wait for another clock cycle to allow PC update
    if (iwb_adr_o !== 24) begin // Assuming write PCL sets PC to address 24
      $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC write PCL failed");
    end
  endtask

endmodule
