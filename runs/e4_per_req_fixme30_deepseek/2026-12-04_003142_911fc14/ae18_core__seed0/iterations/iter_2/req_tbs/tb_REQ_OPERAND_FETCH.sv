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
  integer timeout_count = 0;
  parameter TIMEOUT_CYCLES = 200;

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

  // Global timeout watchdog
  initial begin
    #500000;
    $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Global timeout - simulation hung");
  end

  // Task: Reset DUT with proper timing
  task reset_dut();
    begin
      // Initialize all inputs
      rst_i = 1;
      iwb_dat_i = 16'h0000;
      iwb_ack_i = 0;
      dwb_dat_i = 8'h00;
      dwb_ack_i = 0;
      int_i = 2'b00;
      inte_i = 2'b00;
      
      // Hold reset for 10 clock cycles
      repeat (10) @(negedge clk_i);
      
      // Deassert reset on negedge
      rst_i = 0;
      
      // Wait for reset to propagate and DUT to stabilize
      repeat (10) @(negedge clk_i);
      
      // Verify DUT is out of reset
      if (wb_rst_o !== 0) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] DUT did not exit reset state");
      end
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
      // Provide instruction acknowledge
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
      // Check write enable if expected
      if (expect_write && dwb_we_o !== 1) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Expected write operation but got read");
      end
      if (!expect_write && dwb_we_o !== 0) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Expected read operation but got write");
      end
      // Provide data acknowledge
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

  // Task: Set FSR register
  task set_fsr(input [1:0] fsr_num, input [11:0] value);
    begin
      logic [7:0] high_byte, low_byte;
      logic [11:0] fsr_addr_high, fsr_addr_low;
      
      high_byte = value[11:8];
      low_byte = value[7:0];
      
      case (fsr_num)
        2'b00: begin
          fsr_addr_high = 12'hFEA; // FSR0H
          fsr_addr_low = 12'hFE9;  // FSR0L
        end
        2'b01: begin
          fsr_addr_high = 12'hFE2; // FSR1H
          fsr_addr_low = 12'hFE1;  // FSR1L
        end
        2'b10: begin
          fsr_addr_high = 12'hFDA; // FSR2H
          fsr_addr_low = 12'hFD9;  // FSR2L
        end
        default: begin
          $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Invalid FSR number");
        end
      endcase
      
      // Load high byte
      execute_instruction(16'b0000_1110_0000_0000 | high_byte);
      execute_instruction_dmem(16'b0000_0010_0000_0000 | fsr_addr_high, 1);
      
      // Load low byte
      execute_instruction(16'b0000_1110_0000_0000 | low_byte);
      execute_instruction_dmem(16'b0000_0010_0000_0000 | fsr_addr_low, 1);
    end
  endtask

  // Task: Test operand from WREG
  task test_operand_from_wreg();
    begin
      // MOVWF 0x20 - move WREG to file register 0x20
      execute_instruction_dmem(16'b0000_0010_0010_0000, 1);
      if (dwb_adr_o !== 12'h020) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_wreg - wrong address %h, expected 0x020", dwb_adr_o);
      end
      test_count++;
    end
  endtask

  // Task: Test operand from file register
  task test_operand_from_file();
    begin
      // MOVF 0x20, W - move file register 0x20 to WREG
      execute_instruction_dmem(16'b0010_1101_0010_0000, 0);
      if (dwb_adr_o !== 12'h020) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_file - wrong address %h, expected 0x020", dwb_adr_o);
      end
      dwb_dat_i = 8'hAB;
      test_count++;
    end
  endtask

  // Task: Test operand from literal
  task test_operand_from_literal();
    begin
      // MOVLW 0x42 - move literal to WREG
      execute_instruction(16'b0000_1110_0100_0010);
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
      execute_instruction_dmem(16'b0100_1000_0010_0011, 0);
      if (dwb_adr_o !== 12'h020) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_mask - wrong address %h, expected 0x020", dwb_adr_o);
      end
      dwb_dat_i = 8'hFF;
      test_count++;
    end
  endtask

  // Task: Test target from file
  task test_target_from_file();
    begin
      // MOVWF 0x30 - move WREG to file register 0x30
      execute_instruction_dmem(16'b0000_0010_0011_0000, 1);
      if (dwb_adr_o !== 12'h030) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_file - wrong address %h, expected 0x030", dwb_adr_o);
      end
      test_count++;
    end
  endtask

  // Task: Test target from literal
  task test_target_from_literal();
    begin
      // MOVLB 0x02 - move literal to BSR
      execute_instruction(16'b0000_0000_0000_0010);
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
      execute_instruction_dmem(16'b0001_1101_0010_0000, 0);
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
      execute_instruction(16'b0000_0000_0000_0001);
      // Now access file register with BSR
      execute_instruction_dmem(16'b0010_1101_0010_0000, 0);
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
      execute_instruction_dmem(16'b0010_1101_0010_0000, 0);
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
      execute_instruction_dmem(16'b0010_1101_0010_0101, 0);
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
      set_fsr(2'b00, 12'h100);
      // Access INDF0 (address 0xFFEF)
      execute_instruction_dmem(16'b0010_1101_1110_1111, 0);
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
      set_fsr(2'b01, 12'h200);
      // Access INDF1 (address 0xFFE7)
      execute_instruction_dmem(16'b0010_1101_1110_0111, 0);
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
      set_fsr(2'b10, 12'h300);
      // Access INDF2 (address 0xFFDF)
      execute_instruction_dmem(16'b0010_1101_1110_1111, 0);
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
      set_fsr(2'b00, 12'h100);
      // Access PREINC0 (address 0xFFEC)
      execute_instruction_dmem(16'b0010_1101_1110_1100, 0);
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
      set_fsr(2'b01, 12'h200);
      // Access POSTINC1 (address 0xFFE6)
      execute_instruction_dmem(16'b0010_1101_1110_0110, 0);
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
      set_fsr(2'b10, 12'h300);
      // Access POSTDEC2 (address 0xFFDD)
      execute_instruction_dmem(16'b0010_1101_1110_1101, 0);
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

    // Reset DUT with proper timing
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
