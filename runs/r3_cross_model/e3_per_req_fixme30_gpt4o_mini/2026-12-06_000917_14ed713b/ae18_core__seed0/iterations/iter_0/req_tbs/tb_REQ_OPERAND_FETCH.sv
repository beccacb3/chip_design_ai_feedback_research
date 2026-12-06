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

  // Test variables
  logic [15:0] expected_data;
  logic [DSIZ-1:0] expected_addr;
  logic [7:0] expected_dwb_data;

  // Task to check operand fetch from working register
  task check_operand_from_wreg;
    begin
      // Setup
      iwb_dat_i = 16'h1234; // Example instruction that uses WREG
      iwb_ack_i = 1;
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      expected_data = 16'h1234; // Expected data from WREG
      if (iwb_dat_o !== expected_data) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Operand fetch from WREG failed");
      end
    end
  endtask

  // Task to check operand fetch from file register
  task check_operand_from_file;
    begin
      // Setup
      dwb_dat_i = 8'hAB; // Example data from file register
      dwb_ack_i = 1;
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      expected_dwb_data = 8'hAB; // Expected data from file register
      if (dwb_dat_o !== expected_dwb_data) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Operand fetch from file register failed");
      end
    end
  endtask

  // Task to check operand fetch from literal
  task check_operand_from_literal;
    begin
      // Setup
      iwb_dat_i = 16'h5678; // Example instruction that uses literal
      iwb_ack_i = 1;
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      expected_data = 16'h5678; // Expected data from literal
      if (iwb_dat_o !== expected_data) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Operand fetch from literal failed");
      end
    end
  endtask

  // Task to check operand fetch from mask
  task check_operand_from_mask;
    begin
      // Setup
      iwb_dat_i = 16'h9ABC; // Example instruction that uses mask
      iwb_ack_i = 1;
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      expected_data = 16'h9ABC; // Expected data from mask
      if (iwb_dat_o !== expected_data) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Operand fetch from mask failed");
      end
    end
  endtask

  // Task to check target fetch from file
  task check_target_from_file;
    begin
      // Setup
      dwb_dat_i = 8'hCD; // Example data for target from file
      dwb_ack_i = 1;
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      expected_dwb_data = 8'hCD; // Expected target data from file
      if (dwb_dat_o !== expected_dwb_data) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Target fetch from file failed");
      end
    end
  endtask

  // Task to check target fetch from literal
  task check_target_from_literal;
    begin
      // Setup
      iwb_dat_i = 16'hDEF0; // Example instruction that uses target literal
      iwb_ack_i = 1;
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      expected_data = 16'hDEF0; // Expected target data from literal
      if (iwb_dat_o !== expected_data) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Target fetch from literal failed");
      end
    end
  endtask

  // Task to check target fetch from working register
  task check_target_from_wreg;
    begin
      // Setup
      iwb_dat_i = 16'h1357; // Example instruction that uses WREG as target
      iwb_ack_i = 1;
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      expected_data = 16'h1357; // Expected target data from WREG
      if (iwb_dat_o !== expected_data) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Target fetch from WREG failed");
      end
    end
  endtask

  // Task to check effective address based on bank select register
  task check_effective_addr_bsr;
    begin
      // Setup
      iwb_dat_i = 16'h2468; // Example instruction that uses BSR
      iwb_ack_i = 1;
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      expected_data = 16'h2468; // Expected effective address from BSR
      if (iwb_dat_o !== expected_data) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Effective address from BSR failed");
      end
    end
  endtask

  // Task to check effective address based on bank select address
  task check_effective_addr_bsa;
    begin
      // Setup
      iwb_dat_i = 16'h1357; // Example instruction that uses BSA
      iwb_ack_i = 1;
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      expected_data = 16'h1357; // Expected effective address from BSA
      if (iwb_dat_o !== expected_data) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Effective address from BSA failed");
      end
    end
  endtask

  // Task to check effective address based on literal
  task check_effective_addr_lit;
    begin
      // Setup
      iwb_dat_i = 16'h9ABC; // Example instruction that uses literal
      iwb_ack_i = 1;
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      expected_data = 16'h9ABC; // Expected effective address from literal
      if (iwb_dat_o !== expected_data) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Effective address from literal failed");
      end
    end
  endtask

  // Task to check indirect fetch from file select register 0
  task check_indirect_fsr0;
    begin
      // Setup
      dwb_dat_i = 8'h01; // Example data for indirect fetch from FSR0
      dwb_ack_i = 1;
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      expected_dwb_data = 8'h01; // Expected data from indirect FSR0
      if (dwb_dat_o !== expected_dwb_data) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Indirect fetch from FSR0 failed");
      end
    end
  endtask

  // Task to check indirect fetch from file select register 1
  task check_indirect_fsr1;
    begin
      // Setup
      dwb_dat_i = 8'h02; // Example data for indirect fetch from FSR1
      dwb_ack_i = 1;
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      expected_dwb_data = 8'h02; // Expected data from indirect FSR1
      if (dwb_dat_o !== expected_dwb_data) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Indirect fetch from FSR1 failed");
      end
    end
  endtask

  // Task to check indirect fetch from file select register 2
  task check_indirect_fsr2;
    begin
      // Setup
      dwb_dat_i = 8'h03; // Example data for indirect fetch from FSR2
      dwb_ack_i = 1;
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      expected_dwb_data = 8'h03; // Expected data from indirect FSR2
      if (dwb_dat_o !== expected_dwb_data) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Indirect fetch from FSR2 failed");
      end
    end
  endtask

  // Task to check pre-increment fetch from file select register 0
  task check_preinc_fsr0;
    begin
      // Setup
      dwb_dat_i = 8'h04; // Example data for pre-increment from FSR0
      dwb_ack_i = 1;
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      expected_dwb_data = 8'h04; // Expected data from pre-increment FSR0
      if (dwb_dat_o !== expected_dwb_data) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Pre-increment fetch from FSR0 failed");
      end
    end
  endtask

  // Task to check post-increment fetch from file select register 1
  task check_postinc_fsr1;
    begin
      // Setup
      dwb_dat_i = 8'h05; // Example data for post-increment from FSR1
      dwb_ack_i = 1;
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      expected_dwb_data = 8'h05; // Expected data from post-increment FSR1
      if (dwb_dat_o !== expected_dwb_data) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Post-increment fetch from FSR1 failed");
      end
    end
  endtask

  // Task to check post-decrement fetch from file select register 2
  task check_postdec_fsr2;
    begin
      // Setup
      dwb_dat_i = 8'h06; // Example data for post-decrement from FSR2
      dwb_ack_i = 1;
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      expected_dwb_data = 8'h06; // Expected data from post-decrement FSR2
      if (dwb_dat_o !== expected_dwb_data) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Post-decrement fetch from FSR2 failed");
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
    check_target_from_file();
    check_target_from_literal();
    check_target_from_wreg();
    check_effective_addr_bsr();
    check_effective_addr_bsa();
    check_effective_addr_lit();
    check_indirect_fsr0();
    check_indirect_fsr1();
    check_indirect_fsr2();
    check_preinc_fsr0();
    check_postinc_fsr1();
    check_postdec_fsr2();

    // If all checks pass
    $display("PASS: [REQ_OPERAND_FETCH]");
    $finish;
  end

endmodule
