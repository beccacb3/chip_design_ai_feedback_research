`timescale 1ns/1ps

module tb_REQ_OPERAND_FETCH;

  // DUT parameters
  parameter ISIZ = 20;
  parameter DSIZ = 12;
  parameter WSIZ = 16;

  // DUT signals
  logic clk_i, rst_i;
  logic [15:0] iwb_dat_i;
  logic iwb_ack_i;
  logic [7:0] dwb_dat_i;
  logic dwb_ack_i;
  logic [1:0] int_i;
  logic [7:6] inte_i;
  logic wb_clk_o, wb_rst_o;
  logic [ISIZ-1:0] iwb_adr_o;
  logic [15:0] iwb_dat_o;
  logic iwb_stb_o, iwb_we_o;
  logic [1:0] iwb_sel_o;
  logic [DSIZ-1:0] dwb_adr_o;
  logic [7:0] dwb_dat_o;
  logic dwb_stb_o, dwb_we_o;

  // Testbench control
  integer test_count = 0;
  integer error_count = 0;
  integer timeout_count = 0;
  parameter TIMEOUT_CYCLES = 100;

  // DUT instantiation
  ae18_core #(
    .ISIZ(ISIZ),
    .DSIZ(DSIZ),
    .WSIZ(WSIZ)
  ) dut (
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
    forever #5 clk_i = ~clk_i;
  end

  // Timeout watchdog
  initial begin
    #100000;
    $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Global timeout - simulation hung");
  end

  // Task: Reset DUT
  task reset_dut();
    begin
      rst_i = 1;
      iwb_dat_i = 16'h0000;
      iwb_ack_i = 0;
      dwb_dat_i = 8'h00;
      dwb_ack_i = 0;
      int_i = 2'b00;
      inte_i = 2'b00;
      repeat (4) @(negedge clk_i);
      rst_i = 0;
      repeat (4) @(negedge clk_i);
    end
  endtask

  // Task: Wait for instruction fetch with timeout
  task wait_for_ifetch();
    begin
      integer wait_count;
      wait_count = 0;
      while (iwb_stb_o !== 1) begin
        @(negedge clk_i);
        wait_count++;
        if (wait_count > TIMEOUT_CYCLES) begin
          $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Timeout waiting for instruction fetch strobe");
        end
      end
      // Provide instruction
      @(negedge clk_i);
      iwb_ack_i = 1;
      @(negedge clk_i);
      iwb_ack_i = 0;
      @(negedge clk_i);
    end
  endtask

  // Task: Wait for data memory access with timeout
  task wait_for_dmem(input logic expect_write);
    begin
      integer wait_count;
      wait_count = 0;
      while (dwb_stb_o !== 1) begin
        @(negedge clk_i);
        wait_count++;
        if (wait_count > TIMEOUT_CYCLES) begin
          $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Timeout waiting for data memory strobe");
        end
      end
      @(negedge clk_i);
      dwb_ack_i = 1;
      @(negedge clk_i);
      dwb_ack_i = 0;
      @(negedge clk_i);
    end
  endtask

  // Task: Execute a single instruction
  task execute_instruction(input [15:0] instruction);
    begin
      iwb_dat_i = instruction;
      @(negedge clk_i);
      wait_for_ifetch();
    end
  endtask

  // Task: Execute instruction and wait for data memory access
  task execute_instruction_dmem(input [15:0] instruction, input logic expect_write);
    begin
      iwb_dat_i = instruction;
      @(negedge clk_i);
      wait_for_ifetch();
      wait_for_dmem(expect_write);
    end
  endtask

  // Task: Test operand from WREG
  task test_operand_from_wreg();
    begin
      // MOVWF 0x20 - move WREG to file register 0x20
      // Opcode: 0000 0010 0010 0000 (MOVWF)
      execute_instruction_dmem(16'b0000_0010_0010_0000, 1);
      // Check that data bus address is correct
      if (dwb_adr_o !== 12'h020) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_wreg - wrong address %h, expected 0x020", dwb_adr_o);
      end
      if (dwb_we_o !== 1) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_wreg - should be write operation");
      end
      test_count++;
    end
  endtask

  // Task: Test operand from file register
  task test_operand_from_file();
    begin
      // MOVF 0x20, W - move file register 0x20 to WREG
      // Opcode: 0010 1101 0010 0000 (MOVF)
      execute_instruction_dmem(16'b0010_1101_0010_0000, 0);
      // Check data bus address
      if (dwb_adr_o !== 12'h020) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_file - wrong address %h, expected 0x020", dwb_adr_o);
      end
      if (dwb_we_o !== 0) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_file - should be read operation");
      end
      // Provide data
      dwb_dat_i = 8'hAB;
      test_count++;
    end
  endtask

  // Task: Test operand from literal
  task test_operand_from_literal();
    begin
      // MOVLW 0x42 - move literal to WREG
      // Opcode: 0000 1110 0100 0010
      execute_instruction(16'b0000_1110_0100_0010);
      // No data memory access expected
      if (dwb_stb_o !== 0) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_literal - data bus should not be strobed");
      end
      test_count++;
    end
  endtask

  // Task: Test operand from mask
  task test_operand_from_mask();
    begin
      // BCF 0x20, 3 - bit clear file register 0x20 bit 3
      // Opcode: 0100 1000 0010 0011
      execute_instruction_dmem(16'b0100_1000_0010_0011, 0);
      // Check data bus address
      if (dwb_adr_o !== 12'h020) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_mask - wrong address %h, expected 0x020", dwb_adr_o);
      end
      if (dwb_we_o !== 0) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_mask - should be read operation");
      end
      dwb_dat_i = 8'hFF;
      test_count++;
    end
  endtask

  // Task: Test target from file
  task test_target_from_file();
    begin
      // MOVWF 0x30 - move WREG to file register 0x30
      // Opcode: 0000 0010 0011 0000
      execute_instruction_dmem(16'b0000_0010_0011_0000, 1);
      // Check data bus address
      if (dwb_adr_o !== 12'h030) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_file - wrong address %h, expected 0x030", dwb_adr_o);
      end
      if (dwb_we_o !== 1) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_file - should be write operation");
      end
      test_count++;
    end
  endtask

  // Task: Test target from literal
  task test_target_from_literal();
    begin
      // MOVLB 0x02 - move literal to BSR
      // Opcode: 0000 0000 0000 0010
      execute_instruction(16'b0000_0000_0000_0010);
      // No data memory access expected for literal target
      if (dwb_stb_o !== 0) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_literal - data bus should not be strobed");
      end
      test_count++;
    end
  endtask

  // Task: Test target from WREG
  task test_target_from_wreg();
    begin
      // ADDWF 0x20, W - add file register to WREG, store in WREG
      // Opcode: 0001 1101 0010 0000
      execute_instruction_dmem(16'b0001_1101_0010_0000, 0);
      // Check data bus address
      if (dwb_adr_o !== 12'h020) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_wreg - wrong address %h, expected 0x020", dwb_adr_o);
      end
      dwb_dat_i = 8'h10;
      test_count++;
    end
  endtask

  // Task: Test effective address with BSR
  task test_effective_addr_bsr();
    begin
      // Set BSR to 0x01 first
      // MOVLB 0x01
      execute_instruction(16'b0000_0000_0000_0001);
      // Now access file register with BSR
      // MOVF 0x20, W - should use BSR for bank
      execute_instruction_dmem(16'b0010_1101_0010_0000, 0);
      // Check address - BSR=1, so address should be 0x120
      if (dwb_adr_o !== 12'h120) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_bsr - wrong address %h, expected 0x120", dwb_adr_o);
      end
      dwb_dat_i = 8'h55;
      test_count++;
    end
  endtask

  // Task: Test effective address with BSA
  task test_effective_addr_bsa();
    begin
      // Access with BSA (bank select address)
      // MOVF 0x20, W with BSA
      execute_instruction_dmem(16'b0010_1101_0010_0000, 0);
      // Check address - should be direct address
      if (dwb_adr_o !== 12'h020) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_bsa - wrong address %h, expected 0x020", dwb_adr_o);
      end
      dwb_dat_i = 8'hAA;
      test_count++;
    end
  endtask

  // Task: Test effective address with literal
  task test_effective_addr_lit();
    begin
      // Access with literal address
      // MOVF 0x25, W
      execute_instruction_dmem(16'b0010_1101_0010_0101, 0);
      // Check address
      if (dwb_adr_o !== 12'h025) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_lit - wrong address %h, expected 0x025", dwb_adr_o);
      end
      dwb_dat_i = 8'h33;
      test_count++;
    end
  endtask

  // Task: Test indirect FSR0
  task test_indirect_fsr0();
    begin
      // Set FSR0 to 0x100
      // MOVLW 0x01
      execute_instruction(16'b0000_1110_0000_0001);
      // MOVWF FSR0H (address 0xFFEA)
      execute_instruction_dmem(16'b0000_0010_1110_1010, 1);
      // MOVLW 0x00
      execute_instruction(16'b0000_1110_0000_0000);
      // MOVWF FSR0L (address 0xFFE9)
      execute_instruction_dmem(16'b0000_0010_1110_1001, 1);
      // Now access INDF0 (address 0xFFEF)
      // MOVF INDF0, W
      execute_instruction_dmem(16'b0010_1101_1110_1111, 0);
      // Check address - should be 0x100
      if (dwb_adr_o !== 12'h100) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr0 - wrong address %h, expected 0x100", dwb_adr_o);
      end
      dwb_dat_i = 8'h77;
      test_count++;
    end
  endtask

  // Task: Test indirect FSR1
  task test_indirect_fsr1();
    begin
      // Set FSR1 to 0x200
      // MOVLW 0x02
      execute_instruction(16'b0000_1110_0000_0010);
      // MOVWF FSR1H (address 0xFFE2)
      execute_instruction_dmem(16'b0000_0010_1110_0010, 1);
      // MOVLW 0x00
      execute_instruction(16'b0000_1110_0000_0000);
      // MOVWF FSR1L (address 0xFFE1)
      execute_instruction_dmem(16'b0000_0010_1110_0001, 1);
      // Now access INDF1 (address 0xFFE7)
      // MOVF INDF1, W
      execute_instruction_dmem(16'b0010_1101_1110_0111, 0);
      // Check address - should be 0x200
      if (dwb_adr_o !== 12'h200) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr1 - wrong address %h, expected 0x200", dwb_adr_o);
      end
      dwb_dat_i = 8'h88;
      test_count++;
    end
  endtask

  // Task: Test indirect FSR2
  task test_indirect_fsr2();
    begin
      // Set FSR2 to 0x300
      // MOVLW 0x03
      execute_instruction(16'b0000_1110_0000_0011);
      // MOVWF FSR2H (address 0xFFDA)
      execute_instruction_dmem(16'b0000_0010_1110_1010, 1);
      // MOVLW 0x00
      execute_instruction(16'b0000_1110_0000_0000);
      // MOVWF FSR2L (address 0xFFD9)
      execute_instruction_dmem(16'b0000_0010_1110_1001, 1);
      // Now access INDF2 (address 0xFFDF)
      // MOVF INDF2, W
      execute_instruction_dmem(16'b0010_1101_1110_1111, 0);
      // Check address - should be 0x300
      if (dwb_adr_o !== 12'h300) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr2 - wrong address %h, expected 0x300", dwb_adr_o);
      end
      dwb_dat_i = 8'h99;
      test_count++;
    end
  endtask

  // Task: Test pre-increment FSR0
  task test_preinc_fsr0();
    begin
      // Set FSR0 to 0x100
      // MOVLW 0x01
      execute_instruction(16'b0000_1110_0000_0001);
      // MOVWF FSR0H (address 0xFFEA)
      execute_instruction_dmem(16'b0000_0010_1110_1010, 1);
      // MOVLW 0x00
      execute_instruction(16'b0000_1110_0000_0000);
      // MOVWF FSR0L (address 0xFFE9)
      execute_instruction_dmem(16'b0000_0010_1110_1001, 1);
      // Now access PREINC0 (address 0xFFEC)
      // MOVF PREINC0, W
      execute_instruction_dmem(16'b0010_1101_1110_1100, 0);
      // Check address - should be 0x101 (pre-incremented)
      if (dwb_adr_o !== 12'h101) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] preinc_fsr0 - wrong address %h, expected 0x101", dwb_adr_o);
      end
      dwb_dat_i = 8'h11;
      test_count++;
    end
  endtask

  // Task: Test post-increment FSR1
  task test_postinc_fsr1();
    begin
      // Set FSR1 to 0x200
      // MOVLW 0x02
      execute_instruction(16'b0000_1110_0000_0010);
      // MOVWF FSR1H (address 0xFFE2)
      execute_instruction_dmem(16'b0000_0010_1110_0010, 1);
      // MOVLW 0x00
      execute_instruction(16'b0000_1110_0000_0000);
      // MOVWF FSR1L (address 0xFFE1)
      execute_instruction_dmem(16'b0000_0010_1110_0001, 1);
      // Now access POSTINC1 (address 0xFFE6)
      // MOVF POSTINC1, W
      execute_instruction_dmem(16'b0010_1101_1110_0110, 0);
      // Check address - should be 0x200 (post-increment)
      if (dwb_adr_o !== 12'h200) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] postinc_fsr1 - wrong address %h, expected 0x200", dwb_adr_o);
      end
      dwb_dat_i = 8'h22;
      test_count++;
    end
  endtask

  // Task: Test post-decrement FSR2
  task test_postdec_fsr2();
    begin
      // Set FSR2 to 0x300
      // MOVLW 0x03
      execute_instruction(16'b0000_1110_0000_0011);
      // MOVWF FSR2H (address 0xFFDA)
      execute_instruction_dmem(16'b0000_0010_1110_1010, 1);
      // MOVLW 0x00
      execute_instruction(16'b0000_1110_0000_0000);
      // MOVWF FSR2L (address 0xFFD9)
      execute_instruction_dmem(16'b0000_0010_1110_1001, 1);
      // Now access POSTDEC2 (address 0xFFDD)
      // MOVF POSTDEC2, W
      execute_instruction_dmem(16'b0010_1101_1110_1101, 0);
      // Check address - should be 0x300 (post-decrement)
      if (dwb_adr_o !== 12'h300) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] postdec_fsr2 - wrong address %h, expected 0x300", dwb_adr_o);
      end
      dwb_dat_i = 8'h33;
      test_count++;
    end
  endtask

  // Main test sequence
  initial begin
    // Initialize inputs
    rst_i = 1;
    iwb_dat_i = 16'h0000;
    iwb_ack_i = 0;
    dwb_dat_i = 8'h00;
    dwb_ack_i = 0;
    int_i = 2'b00;
    inte_i = 2'b00;

    // Reset DUT
    reset_dut();

    // Run all tests
    test_operand_from_wreg();
    test_operand_from_file();
    test_operand_from_literal();
    test_operand_from_mask();
    test_target_from_file();
    test_target_from_literal();
    test_target_from_wreg();
    test_effective_addr_bsr();
    test_effective_addr_bsa();
    test_effective_addr_lit();
    test_indirect_fsr0();
    test_indirect_fsr1();
    test_indirect_fsr2();
    test_preinc_fsr0();
    test_postinc_fsr1();
    test_postdec_fsr2();

    // Report results
    $display("PASS: [REQ_OPERAND_FETCH]");
    $finish;
  end

endmodule
