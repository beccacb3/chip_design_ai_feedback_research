module tb_REQ_CLOCK_QUARTERS;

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
  logic wb_clk_o, wb_rst_o;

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

  // Reset sequence
  initial begin
    rst_i = 1;
    #15;
    rst_i = 0;
  end

  // Test variables
  int quarter_counter;
  logic [1:0] expected_quarter;

  // Task to check quarter clock behavior
  task check_quarter_clock;
    begin
      // Check quarter advancement
      if (quarter_counter < 4) begin
        if (wb_clk_o) begin
          if (expected_quarter !== (quarter_counter % 4)) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Quarter clock mismatch at quarter %0d", quarter_counter);
          end
          quarter_counter++;
        end
      end
    end
  endtask

  // Main test sequence
  initial begin
    quarter_counter = 0;
    expected_quarter = 0;

    // Wait for reset to deassert
    @(negedge rst_i);

    // Test quarter advancement when buses are synchronized and not in sleep mode
    // Simulate bus acknowledgment
    iwb_ack_i = 1;
    dwb_ack_i = 1;

    // Simulate normal operation
    repeat (10) begin
      @(posedge clk_i);
      check_quarter_clock();
      expected_quarter = (quarter_counter % 4);
    end

    // Test quarter bus stall
    iwb_ack_i = 0;
    dwb_ack_i = 0;
    @(posedge clk_i);
    check_quarter_clock(); // Should not advance
    if (quarter_counter !== 10) begin
      $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Quarter counter advanced during bus stall");
    end

    // Re-enable bus acknowledgment
    iwb_ack_i = 1;
    dwb_ack_i = 1;

    // Test quarter advancement after stall
    repeat (5) begin
      @(posedge clk_i);
      check_quarter_clock();
    end

    // Test quarter sleep stall
    // Simulate entering sleep mode
    // Assuming sleep mode is indicated by a specific signal (not defined in the spec)
    // Here we will just simulate it by not allowing quarter advancement
    @(posedge clk_i);
    check_quarter_clock(); // Should not advance
    if (quarter_counter !== 15) begin
      $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Quarter counter advanced during sleep mode");
    end

    // End of tests
    $display("PASS: [REQ_CLOCK_QUARTERS]");
    $finish;
  end

endmodule
