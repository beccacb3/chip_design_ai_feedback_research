module tb_REQ_CLOCK_QUARTERS;

  // Parameters for the DUT
  localparam ISIZ = 20;
  localparam DSIZ = 12;

  // DUT signals
  logic wb_clk_o, wb_rst_o;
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
  logic clk_i, rst_i;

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

  // Reset generation
  initial begin
    rst_i = 1;
    #15 rst_i = 0; // Release reset after 15 time units
  end

  // Test variables
  int quarter_count;
  logic [1:0] expected_quarter;

  // Task to check quarter clock behavior
  task check_quarter_clock;
    begin
      // Check if the quarter clock advances correctly
      if (quarter_count == 4) begin
        quarter_count = 0; // Reset count after 4 quarters
      end else begin
        quarter_count++;
      end

      // Check the expected quarter state
      case (quarter_count)
        0: expected_quarter = 2'b00; // Q0
        1: expected_quarter = 2'b01; // Q1
        2: expected_quarter = 2'b10; // Q2
        3: expected_quarter = 2'b11; // Q3
      endcase

      // Check if the DUT output matches the expected quarter
      if (quarter_count < 4) begin
        if (dut.wb_clk_o != expected_quarter) begin
          $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Quarter clock mismatch at count %0d", quarter_count);
        end
      end
    end
  endtask

  // Main test sequence
  initial begin
    quarter_count = 0;
    expected_quarter = 2'b00;

    // Wait for reset to be released
    @(negedge rst_i);

    // Simulate various scenarios
    // Scenario 1: Normal operation with quarter advancement
    for (int i = 0; i < 20; i++) begin
      // Simulate bus acknowledgment
      iwb_ack_i = 1;
      dwb_ack_i = 1;
      @(posedge clk_i);
      check_quarter_clock();
    end

    // Scenario 2: Bus stall condition
    dwb_ack_i = 0; // Simulate bus stall
    @(posedge clk_i);
    check_quarter_clock();
    dwb_ack_i = 1; // Release stall

    // Scenario 3: Sleep mode stall
    dut.rFSM = 4'h3; // Set FSM to sleep
    @(posedge clk_i);
    check_quarter_clock();
    dut.rFSM = 4'h0; // Return to normal operation

    // Final check
    $display("PASS: [REQ_CLOCK_QUARTERS]");
    $finish;
  end

endmodule
