module tb_REQ_OPERAND_FETCH;

  // Parameters
  localparam ISIZ = 20;
  localparam DSIZ = 12;
  localparam WSIZ = 16;

  // DUT Signals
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
    forever #5 clk_i = ~clk_i; // 100MHz clock
  end

  // Reset procedure
  initial begin
    rst_i = 1;
    #15;
    rst_i = 0;
    #10;
    rst_i = 1;
  end

  // Task to check operand fetch from working register
  task check_operand_from_wreg;
    begin
      iwb_dat_i = 16'hA000; // Example instruction that uses WREG
      iwb_ack_i = 0; // Initially not acknowledged
      #10; // Wait for the DUT to process
      iwb_ack_i = 1; // Acknowledge after the instruction is stable
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      if (iwb_dat_o !== 16'h00) begin // Assuming WREG is initialized to 0
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Operand fetch from WREG failed");
      end
    end
  endtask

  // Task to check operand fetch from file register
  task check_operand_from_file;
    begin
      dwb_adr_o = 12'hABC; // Address of the file register
      dwb_stb_o = 1; // Assert strobe for data memory access
      dwb_dat_i = 8'hAB; // Example data from file register
      dwb_ack_i = 0; // Initially not acknowledged
      #10; // Wait for the DUT to process
      dwb_ack_i = 1; // Acknowledge after the data is stable
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      if (dwb_dat_o !== 8'hAB) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Operand fetch from file register failed");
      end
      dwb_stb_o = 0; // Deassert strobe after operation
    end
  endtask

  // Task to check operand fetch from literal
  task check_operand_from_literal;
    begin
      iwb_dat_i = 16'h5678; // Example instruction that uses literal
      iwb_ack_i = 0; // Initially not acknowledged
      #10; // Wait for the DUT to process
      iwb_ack_i = 1; // Acknowledge after the instruction is stable
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      if (iwb_dat_o !== 16'h5678) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Operand fetch from literal failed");
      end
    end
  endtask

  // Task to check operand fetch from mask
  task check_operand_from_mask;
    begin
      iwb_dat_i = 16'h9ABC; // Example instruction that uses mask
      iwb_ack_i = 0; // Initially not acknowledged
      #10; // Wait for the DUT to process
      iwb_ack_i = 1; // Acknowledge after the instruction is stable
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      if (iwb_dat_o !== 16'h9ABC) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Operand fetch from mask failed");
      end
    end
  endtask

  // Run all tests
  initial begin
    // Wait for reset
    @(posedge clk_i);
    
    // Execute tests
    check_operand_from_wreg();
    check_operand_from_file();
    check_operand_from_literal();
    check_operand_from_mask();

    // If all checks pass
    $display("PASS: [REQ_OPERAND_FETCH]");
    $finish;
  end

endmodule
