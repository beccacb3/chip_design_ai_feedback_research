module tb_REQ_OPERAND_FETCH;

  // Parameters for the DUT
  localparam ISIZ = 20;
  localparam DSIZ = 12;
  localparam WSIZ = 16;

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
    forever #5 clk_i = ~clk_i; // 100MHz clock
  end

  // Reset procedure
  initial begin
    rst_i = 1;
    #10 rst_i = 0; // Release reset after 10 time units
  end

  // Test procedure
  initial begin
    // Initialize signals
    iwb_dat_i = 0;
    iwb_ack_i = 0;
    dwb_dat_i = 0;
    dwb_ack_i = 0;
    int_i = 0;
    inte_i = 2'b11; // Enable interrupts
    iwb_stb_o = 0;
    iwb_we_o = 0;
    iwb_sel_o = 0;

    // Wait for reset to settle
    @(negedge rst_i);
    
    // Test cases
    test_operand_fetch();
    
    // If all tests pass
    $display("PASS: [REQ_OPERAND_FETCH]");
    $finish;
  end

  // Task to perform operand fetch tests
  task test_operand_fetch();
    // Test operand from working register
    perform_operand_fetch(16'h1234, 16'hFFFF, 2'b00, 16'hFFE8, 1'b0, "operand_from_wreg");

    // Test operand from file register
    perform_operand_fetch(16'h5678, 16'hFFFF, 2'b01, 16'hFFE1, 1'b0, "operand_from_file");

    // Test operand from literal
    perform_operand_fetch(16'h9ABC, 16'hFFFF, 2'b11, 16'h0000, 1'b0, "operand_from_literal");

    // Test operand from mask
    perform_operand_fetch(16'hFFFF, 16'hFFFF, 2'b10, 16'h0000, 1'b0, "operand_from_mask");

    // Test target from file
    perform_target_fetch(16'h5678, 16'hFFFF, 2'b01, 16'hFFE1, 1'b0, "target_from_file");

    // Test target from literal
    perform_target_fetch(16'h9ABC, 16'hFFFF, 2'b11, 16'h0000, 1'b0, "target_from_literal");

    // Test target from working register
    perform_target_fetch(16'h1234, 16'hFFFF, 2'b00, 16'hFFE8, 1'b0, "target_from_wreg");

    // Test effective address with bank select register
    perform_effective_address(16'h0001, 2'b00, "effective_addr_bsr");

    // Test effective address with bank select address
    perform_effective_address(16'h0002, 2'b01, "effective_addr_bsa");

    // Test effective address with literal
    perform_effective_address(16'h0003, 2'b11, "effective_addr_lit");

    // Test indirect fetch from file select register 0
    perform_indirect_fetch(16'hFFE9, "indirect_fsr0");

    // Test indirect fetch from file select register 1
    perform_indirect_fetch(16'hFFE1, "indirect_fsr1");

    // Test indirect fetch from file select register 2
    perform_indirect_fetch(16'hFFDA, "indirect_fsr2");

    // Test pre-increment from file select register 0
    perform_preinc_fetch(16'hFFE9, "preinc_fsr0");

    // Test post-increment from file select register 1
    perform_postinc_fetch(16'hFFE1, "postinc_fsr1");

    // Test post-decrement from file select register 2
    perform_postdec_fetch(16'hFFDA, "postdec_fsr2");
  endtask

  // Task to perform operand fetch
  task perform_operand_fetch(input logic [15:0] expected_data, input logic [15:0] data_mask, input logic [1:0] source, input logic [15:0] address, input logic write_enable, string test_name);
    begin
      // Setup the instruction memory and data memory
      iwb_dat_i = expected_data;
      iwb_ack_i = 1;
      dwb_dat_i = data_mask;
      dwb_ack_i = 1;

      // Drive the DUT to fetch the operand
      iwb_stb_o = 1;
      iwb_we_o = write_enable;
      iwb_sel_o = source;
      iwb_adr_o = address;

      // Wait for the DUT to process
      @(posedge clk_i);
      iwb_stb_o = 0;

      // Check the fetched operand
      if (dwb_dat_o !== expected_data) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %s: Expected %h, got %h", test_name, expected_data, dwb_dat_o);
      end
    end
  endtask

  // Task to perform target fetch
  task perform_target_fetch(input logic [15:0] expected_data, input logic [15:0] data_mask, input logic [1:0] target, input logic [15:0] address, input logic write_enable, string test_name);
    begin
      // Setup the instruction memory and data memory
      iwb_dat_i = expected_data;
      iwb_ack_i = 1;
      dwb_dat_i = data_mask;
      dwb_ack_i = 1;

      // Drive the DUT to fetch the target
      iwb_stb_o = 1;
      iwb_we_o = write_enable;
      iwb_sel_o = target;
      iwb_adr_o = address;

      // Wait for the DUT to process
      @(posedge clk_i);
      iwb_stb_o = 0;

      // Check the fetched target
      if (dwb_dat_o !== expected_data) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %s: Expected %h, got %h", test_name, expected_data, dwb_dat_o);
      end
    end
  endtask

  // Task to perform effective address fetch
  task perform_effective_address(input logic [15:0] expected_address, input logic [1:0] mode, string test_name);
    begin
      // Drive the DUT to compute effective address
      // Assuming some mechanism to set the mode and address
      // This is a placeholder for the actual implementation
      // ...

      // Check the computed effective address
      if (dwb_adr_o !== expected_address) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %s: Expected address %h, got %h", test_name, expected_address, dwb_adr_o);
      end
    end
  endtask

  // Task to perform indirect fetch
  task perform_indirect_fetch(input logic [15:0] expected_data, string test_name);
    begin
      // Setup the instruction memory and data memory
      // Assuming some mechanism to set the indirect fetch
      // This is a placeholder for the actual implementation
      // ...

      // Check the fetched indirect data
      if (dwb_dat_o !== expected_data) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %s: Expected %h, got %h", test_name, expected_data, dwb_dat_o);
      end
    end
  endtask

  // Task to perform pre-increment fetch
  task perform_preinc_fetch(input logic [15:0] expected_data, string test_name);
    begin
      // Setup the instruction memory and data memory
      // Assuming some mechanism to set the pre-increment
      // This is a placeholder for the actual implementation
      // ...

      // Check the fetched pre-increment data
      if (dwb_dat_o !== expected_data) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %s: Expected %h, got %h", test_name, expected_data, dwb_dat_o);
      end
    end
  endtask

  // Task to perform post-increment fetch
  task perform_postinc_fetch(input logic [15:0] expected_data, string test_name);
    begin
      // Setup the instruction memory and data memory
      // Assuming some mechanism to set the post-increment
      // This is a placeholder for the actual implementation
      // ...

      // Check the fetched post-increment data
      if (dwb_dat_o !== expected_data) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %s: Expected %h, got %h", test_name, expected_data, dwb_dat_o);
      end
    end
  endtask

  // Task to perform post-decrement fetch
  task perform_postdec_fetch(input logic [15:0] expected_data, string test_name);
    begin
      // Setup the instruction memory and data memory
      // Assuming some mechanism to set the post-decrement
      // This is a placeholder for the actual implementation
      // ...

      // Check the fetched post-decrement data
      if (dwb_dat_o !== expected_data) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %s: Expected %h, got %h", test_name, expected_data, dwb_dat_o);
      end
    end
  endtask

endmodule
