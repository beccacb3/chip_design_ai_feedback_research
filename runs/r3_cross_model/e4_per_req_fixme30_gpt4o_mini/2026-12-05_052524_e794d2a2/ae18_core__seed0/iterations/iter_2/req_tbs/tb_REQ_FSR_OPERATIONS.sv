module tb_REQ_FSR_OPERATIONS;

  // Parameters
  localparam CLK_PERIOD = 10;
  localparam RESET_TIME = 20;

  // DUT signals
  logic wb_clk_o, wb_rst_o;
  logic [19:0] iwb_adr_o;
  logic [15:0] iwb_dat_o;
  logic iwb_stb_o, iwb_we_o;
  logic [1:0] iwb_sel_o;
  logic [15:0] iwb_dat_i;
  logic iwb_ack_i;
  logic [11:0] dwb_adr_o;
  logic [7:0] dwb_dat_o;
  logic dwb_stb_o, dwb_we_o;
  logic [7:0] dwb_dat_i;
  logic dwb_ack_i;
  logic [1:0] int_i;
  logic [1:0] inte_i;
  logic clk_i, rst_i;

  // Expected values for FSRs
  logic [7:0] expected_fsr0, expected_fsr1, expected_fsr2;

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
    forever #(CLK_PERIOD / 2) clk_i = ~clk_i;
  end

  // Reset sequence
  initial begin
    rst_i = 1;
    #(RESET_TIME) rst_i = 0;
  end

  // Test procedure
  initial begin
    // Wait for reset to complete
    @(negedge rst_i);

    // Initialize FSRs
    initialize_fsr();

    // Test cases for FSR operations
    test_fsr_operations();

    // If all tests pass
    $display("PASS: [REQ_FSR_OPERATIONS]");
    $finish;
  end

  // Task to perform FSR operations tests
  task test_fsr_operations();
    // Test post-increment FSR0
    perform_fsr_operation(0, "postinc");
    expected_fsr0 = expected_fsr0 + 1;
    check_fsr(0, expected_fsr0);

    // Test post-increment FSR1
    perform_fsr_operation(1, "postinc");
    expected_fsr1 = expected_fsr1 + 1;
    check_fsr(1, expected_fsr1);

    // Test post-increment FSR2
    perform_fsr_operation(2, "postinc");
    expected_fsr2 = expected_fsr2 + 1;
    check_fsr(2, expected_fsr2);

    // Test post-decrement FSR0
    perform_fsr_operation(0, "postdec");
    expected_fsr0 = expected_fsr0 - 1;
    check_fsr(0, expected_fsr0);

    // Test post-decrement FSR1
    perform_fsr_operation(1, "postdec");
    expected_fsr1 = expected_fsr1 - 1;
    check_fsr(1, expected_fsr1);

    // Test post-decrement FSR2
    perform_fsr_operation(2, "postdec");
    expected_fsr2 = expected_fsr2 - 1;
    check_fsr(2, expected_fsr2);

    // Test pre-increment FSR0
    perform_fsr_operation(0, "preinc");
    expected_fsr0 = expected_fsr0 + 1;
    check_fsr(0, expected_fsr0);

    // Test pre-increment FSR1
    perform_fsr_operation(1, "preinc");
    expected_fsr1 = expected_fsr1 + 1;
    check_fsr(1, expected_fsr1);

    // Test pre-increment FSR2
    perform_fsr_operation(2, "preinc");
    expected_fsr2 = expected_fsr2 + 1;
    check_fsr(2, expected_fsr2);

    // Test loading FSR0 via LFSR instruction
    perform_lfsr_operation(0);
    check_fsr(0, expected_fsr0);

    // Test loading FSR1 via LFSR instruction
    perform_lfsr_operation(1);
    check_fsr(1, expected_fsr1);

    // Test loading FSR2 via LFSR instruction
    perform_lfsr_operation(2);
    check_fsr(2, expected_fsr2);

    // Test writing to FSR0 high
    write_fsr(0, "high", 8'hAA);
    expected_fsr0[7:0] = 8'hAA;
    check_fsr(0, expected_fsr0);

    // Test writing to FSR1 low
    write_fsr(1, "low", 8'hBB);
    expected_fsr1[7:0] = 8'hBB;
    check_fsr(1, expected_fsr1);

    // Test writing to FSR2 high
    write_fsr(2, "high", 8'hCC);
    expected_fsr2[7:0] = 8'hCC;
    check_fsr(2, expected_fsr2);
  endtask

  // Task to initialize FSRs
  task initialize_fsr();
    expected_fsr0 = 8'h00;
    expected_fsr1 = 8'h00;
    expected_fsr2 = 8'h00;
  endtask

  // Task to perform FSR operations
  task perform_fsr_operation(input int fsr_num, input string operation);
    // Set the appropriate address and data based on fsr_num and operation
    case (operation)
      "postinc": begin
        iwb_adr_o = (fsr_num == 0) ? 16'hFFE9 : (fsr_num == 1) ? 16'hFFE1 : 16'hFFDA; // FSR0, FSR1, FSR2
        iwb_dat_o = 16'h0001; // Example operation data
      end
      "postdec": begin
        iwb_adr_o = (fsr_num == 0) ? 16'hFFE9 : (fsr_num == 1) ? 16'hFFE1 : 16'hFFDA; // FSR0, FSR1, FSR2
        iwb_dat_o = 16'h0002; // Example operation data
      end
      "preinc": begin
        iwb_adr_o = (fsr_num == 0) ? 16'hFFE9 : (fsr_num == 1) ? 16'hFFE1 : 16'hFFDA; // FSR0, FSR1, FSR2
        iwb_dat_o = 16'h0003; // Example operation data
      end
      default: begin
        $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] Invalid operation");
      end
    endcase

    iwb_stb_o = 1;
    iwb_we_o = 1; // Write operation
    @(posedge clk_i); // Wait for clock edge
    iwb_stb_o = 0; // End strobe
    @(posedge clk_i); // Wait for next clock edge
  endtask

  // Task to perform LFSR operation
  task perform_lfsr_operation(input int fsr_num);
    // Set the address for LFSR operation
    iwb_adr_o = (fsr_num == 0) ? 16'hFFD4 : (fsr_num == 1) ? 16'hFFD4 : 16'hFFD4; // Example address for LFSR
    iwb_dat_o = 16'h0004; // Example LFSR data
    iwb_stb_o = 1;
    iwb_we_o = 1; // Write operation
    @(posedge clk_i); // Wait for clock edge
    iwb_stb_o = 0; // End strobe
    @(posedge clk_i); // Wait for next clock edge
  endtask

  // Task to write to FSR
  task write_fsr(input int fsr_num, input string part, input logic [7:0] data);
    // Set the address based on fsr_num and part
    if (part == "high") begin
      iwb_adr_o = (fsr_num == 0) ? 16'hFFEA : (fsr_num == 1) ? 16'hFFE2 : 16'hFFDA; // FSR0H, FSR1H, FSR2H
    end else begin
      iwb_adr_o = (fsr_num == 0) ? 16'hFFE9 : (fsr_num == 1) ? 16'hFFE1 : 16'hFFD9; // FSR0L, FSR1L, FSR2L
    end
    iwb_dat_o = {8'h00, data}; // Write data
    iwb_stb_o = 1;
    iwb_we_o = 1; // Write operation
    @(posedge clk_i); // Wait for clock edge
    iwb_stb_o = 0; // End strobe
    @(posedge clk_i); // Wait for next clock edge
  endtask

  // Task to check FSR values
  task check_fsr(input int fsr_num, input logic [7:0] expected_value);
    logic [7:0] actual_value; // Assume we read this from the DUT
    // Read the actual value from the DUT based on fsr_num
    case (fsr_num)
      0: actual_value = dwb_dat_i; // Read from FSR0
      1: actual_value = dwb_dat_i; // Read from FSR1
      2: actual_value = dwb_dat_i; // Read from FSR2
      default: actual_value = 8'hxx; // Invalid case
    endcase

    if (actual_value !== expected_value) begin
      $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR%d value mismatch. Expected: %h, Actual: %h", fsr_num, expected_value, actual_value);
    end
  endtask

endmodule
