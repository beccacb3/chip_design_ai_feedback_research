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
      @(negedge clk_i);
      rst_i = 0;
      @(negedge clk_i);
    end
  endtask

  // Task: Wait for instruction fetch
  task wait_for_ifetch();
    begin
      // Wait for strobe
      wait(iwb_stb_o === 1);
      // Provide instruction
      @(negedge clk_i);
      iwb_ack_i = 1;
      @(negedge clk_i);
      iwb_ack_i = 0;
    end
  endtask

  // Task: Wait for data memory access
  task wait_for_dmem(input logic expect_write);
    begin
      wait(dwb_stb_o === 1);
      @(negedge clk_i);
      if (expect_write) begin
        dwb_ack_i = 1;
      end else begin
        dwb_ack_i = 1;
      end
      @(negedge clk_i);
      dwb_ack_i = 0;
    end
  endtask

  // Task: Check operand from WREG
  task test_operand_from_wreg();
    begin
      // MOVWF 0x20 - move WREG to file register 0x20
      // Opcode: 0000 0010 0010 0000 (MOVWF)
      iwb_dat_i = 16'b0000_0010_0010_0000;
      @(negedge clk_i);
      wait_for_ifetch();
      // Check that data bus is not driven for WREG source
      if (dwb_stb_o !== 0) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_wreg - data bus should not be strobed for WREG source");
      end
      test_count++;
    end
  endtask

  // Task: Test operand from file register
  task test_operand_from_file();
    begin
      // MOVF 0x20, W - move file register 0x20 to WREG
      // Opcode: 0010 1101 0010 0000 (MOVF)
      iwb_dat_i = 16'b0010_1101_0010_0000;
      @(negedge clk_i);
      wait_for_ifetch();
      // Check data bus address
      if (dwb_adr_o !== 12'h020) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_file - wrong address %h, expected 0x020", dwb_adr_o);
      end
      if (dwb_stb_o !== 1) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_file - strobe not asserted");
      end
      if (dwb_we_o !== 0) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_file - should be read operation");
      end
      // Provide data
      dwb_dat_i = 8'hAB;
      wait_for_dmem(0);
      test_count++;
    end
  endtask

  // Task: Test operand from literal
  task test_operand_from_literal();
    begin
      // MOVLW 0x42 - move literal to WREG
      // Opcode: 0000 1110 0100 0010
      iwb_dat_i = 16'b0000_1110_0100_0010;
      @(negedge clk_i);
      wait_for_ifetch();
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
      iwb_dat_i = 16'b0100_1000_0010_0011;
      @(negedge clk_i);
      wait_for_ifetch();
      // Check data bus address
      if (dwb_adr_o !== 12'h020) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_mask - wrong address %h, expected 0x020", dwb_adr_o);
      end
      if (dwb_stb_o !== 1) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_mask - strobe not asserted");
      end
      dwb_dat_i = 8'hFF;
      wait_for_dmem(0);
      test_count++;
    end
  endtask

  // Task: Test target from file
  task test_target_from_file();
    begin
      // MOVWF 0x30 - move WREG to file register 0x30
      // Opcode: 0000 0010 0011 0000
      iwb_dat_i = 16'b0000_0010_0011_0000;
      @(negedge clk_i);
      wait_for_ifetch();
      // Check data bus address
      if (dwb_adr_o !== 12'h030) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_file - wrong address %h, expected 0x030", dwb_adr_o);
      end
      if (dwb_we_o !== 1) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_file - should be write operation");
      end
      wait_for_dmem(1);
      test_count++;
    end
  endtask

  // Task: Test target from literal
  task test_target_from_literal();
    begin
      // MOVLB 0x02 - move literal to BSR
      // Opcode: 0000 0000 0000 0010 (approximate)
      iwb_dat_i = 16'b0000_0000_0000_0010;
      @(negedge clk_i);
      wait_for_ifetch();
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
      iwb_dat_i = 16'b0001_1101_0010_0000;
      @(negedge clk_i);
      wait_for_ifetch();
      // Check data bus address
      if (dwb_adr_o !== 12'h020) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_wreg - wrong address %h, expected 0x020", dwb_adr_o);
      end
      dwb_dat_i = 8'h10;
      wait_for_dmem(0);
      test_count++;
    end
  endtask

  // Task: Test effective address with BSR
  task test_effective_addr_bsr();
    begin
      // Set BSR to 0x01 first
      // MOVLB 0x01
      iwb_dat_i = 16'b0000_0000_0000_0001;
      @(negedge clk_i);
      wait_for_ifetch();
      // Now access file register with BSR
      // MOVF 0x20, W - should use BSR for bank
      iwb_dat_i = 16'b0010_1101_0010_0000;
      @(negedge clk_i);
      wait_for_ifetch();
      // Check address - BSR=1, so address should be 0x120
      if (dwb_adr_o !== 12'h120) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_bsr - wrong address %h, expected 0x120", dwb_adr_o);
      end
      dwb_dat_i = 8'h55;
      wait_for_dmem(0);
      test_count++;
    end
  endtask

  // Task: Test effective address with BSA
  task test_effective_addr_bsa();
    begin
      // Access with BSA (bank select address)
      // MOVF 0x20, W with BSA
      iwb_dat_i = 16'b0010_1101_0010_0000;
      @(negedge clk_i);
      wait_for_ifetch();
      // Check address - should be direct address
      if (dwb_adr_o !== 12'h020) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_bsa - wrong address %h, expected 0x020", dwb_adr_o);
      end
      dwb_dat_i = 8'hAA;
      wait_for_dmem(0);
      test_count++;
    end
  endtask

  // Task: Test effective address with literal
  task test_effective_addr_lit();
    begin
      // Access with literal address
      // MOVF 0x25, W
      iwb_dat_i = 16'b0010_1101_0010_0101;
      @(negedge clk_i);
      wait_for_ifetch();
      // Check address
      if (dwb_adr_o !== 12'h025) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_lit - wrong address %h, expected 0x025", dwb_adr_o);
      end
      dwb_dat_i = 8'h33;
      wait_for_dmem(0);
      test_count++;
    end
  endtask

  // Task: Test indirect FSR0
  task test_indirect_fsr0();
    begin
      // Set FSR0 to 0x100
      // MOVLW 0x00
      iwb_dat_i = 16'b0000_1110_0000_0000;
      @(negedge clk_i);
      wait_for_ifetch();
      // MOVWF FSR0H
      iwb_dat_i = 16'b0000_0010_1110_1010;
      @(negedge clk_i);
      wait_for_ifetch();
      wait_for_dmem(1);
      // MOVLW 0x10
      iwb_dat_i = 16'b0000_1110_0001_0000;
      @(negedge clk_i);
      wait_for_ifetch();
      // MOVWF FSR0L
      iwb_dat_i = 16'b0000_0010_1110_1001;
      @(negedge clk_i);
      wait_for_ifetch();
      wait_for_dmem(1);
      // Now access INDF0
      // MOVF INDF0, W
      iwb_dat_i = 16'b0010_1101_1110_1111;
      @(negedge clk_i);
      wait_for_ifetch();
      // Check address - should be 0x100
      if (dwb_adr_o !== 12'h100) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr0 - wrong address %h, expected 0x100", dwb_adr_o);
      end
      dwb_dat_i = 8'h77;
      wait_for_dmem(0);
      test_count++;
    end
  endtask

  // Task: Test indirect FSR1
  task test_indirect_fsr1();
    begin
      // Set FSR1 to 0x200
      // MOVLW 0x02
      iwb_dat_i = 16'b0000_1110_0000_0010;
      @(negedge clk_i);
      wait_for_ifetch();
      // MOVWF FSR1H
      iwb_dat_i = 16'b0000_0010_1110_0010;
      @(negedge clk_i);
      wait_for_ifetch();
      wait_for_dmem(1);
      // MOVLW 0x00
      iwb_dat_i = 16'b0000_1110_0000_0000;
      @(negedge clk_i);
      wait_for_ifetch();
      // MOVWF FSR1L
      iwb_dat_i = 16'b0000_0010_1110_0001;
      @(negedge clk_i);
      wait_for_ifetch();
      wait_for_dmem(1);
      // Now access INDF1
      // MOVF INDF1, W
      iwb_dat_i = 16'b0010_1101_1110_0111;
      @(negedge clk_i);
      wait_for_ifetch();
      // Check address - should be 0x200
      if (dwb_adr_o !== 12'h200) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr1 - wrong address %h, expected 0x200", dwb_adr_o);
      end
      dwb_dat_i = 8'h88;
      wait_for_dmem(0);
      test_count++;
    end
  endtask

  // Task: Test indirect FSR2
  task test_indirect_fsr2();
    begin
      // Set FSR2 to 0x300
      // MOVLW 0x03
      iwb_dat_i = 16'b0000_1110_0000_0011;
      @(negedge clk_i);
      wait_for_ifetch();
      // MOVWF FSR2H
      iwb_dat_i = 16'b0000_0010_1110_1010;
      @(negedge clk_i);
      wait_for_ifetch();
      wait_for_dmem(1);
      // MOVLW 0x00
      iwb_dat_i = 16'b0000_1110_0000_0000;
      @(negedge clk_i);
      wait_for_ifetch();
      // MOVWF FSR2L
      iwb_dat_i = 16'b0000_0010_1110_1001;
      @(negedge clk_i);
      wait_for_ifetch();
      wait_for_dmem(1);
      // Now access INDF2
      // MOVF INDF2, W
      iwb_dat_i = 16'b0010_1101_1110_1111;
      @(negedge clk_i);
      wait_for_ifetch();
      // Check address - should be 0x300
      if (dwb_adr_o !== 12'h300) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr2 - wrong address %h, expected 0x300", dwb_adr_o);
      end
      dwb_dat_i = 8'h99;
      wait_for_dmem(0);
      test_count++;
    end
  endtask

  // Task: Test pre-increment FSR0
  task test_preinc_fsr0();
    begin
      // Set FSR0 to 0x100
      // MOVLW 0x01
      iwb_dat_i = 16'b0000_1110_0000_0001;
      @(negedge clk_i);
      wait_for_ifetch();
      // MOVWF FSR0H
      iwb_dat_i = 16'b0000_0010_1110_1010;
      @(negedge clk_i);
      wait_for_ifetch();
      wait_for_dmem(1);
      // MOVLW 0x00
      iwb_dat_i = 16'b0000_1110_0000_0000;
      @(negedge clk_i);
      wait_for_ifetch();
      // MOVWF FSR0L
      iwb_dat_i = 16'b0000_0010_1110_1001;
      @(negedge clk_i);
      wait_for_ifetch();
      wait_for_dmem(1);
      // Now access PREINC0
      // MOVF PREINC0, W
      iwb_dat_i = 16'b0010_1101_1110_1100;
      @(negedge clk_i);
      wait_for_ifetch();
      // Check address - should be 0x101 (pre-incremented)
      if (dwb_adr_o !== 12'h101) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] preinc_fsr0 - wrong address %h, expected 0x101", dwb_adr_o);
      end
      dwb_dat_i = 8'h11;
      wait_for_dmem(0);
      test_count++;
    end
  endtask

  // Task: Test post-increment FSR1
  task test_postinc_fsr1();
    begin
      // Set FSR1 to 0x200
      // MOVLW 0x02
      iwb_dat_i = 16'b0000_1110_0000_0010;
      @(negedge clk_i);
      wait_for_ifetch();
      // MOVWF FSR1H
      iwb_dat_i = 16'b0000_0010_1110_0010;
      @(negedge clk_i);
      wait_for_ifetch();
      wait_for_dmem(1);
      // MOVLW 0x00
      iwb_dat_i = 16'b0000_1110_0000_0000;
      @(negedge clk_i);
      wait_for_ifetch();
      // MOVWF FSR1L
      iwb_dat_i = 16'b0000_0010_1110_0001;
      @(negedge clk_i);
      wait_for_ifetch();
      wait_for_dmem(1);
      // Now access POSTINC1
      // MOVF POSTINC1, W
      iwb_dat_i = 16'b0010_1101_1110_0110;
      @(negedge clk_i);
      wait_for_ifetch();
      // Check address - should be 0x200 (post-increment)
      if (dwb_adr_o !== 12'h200) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] postinc_fsr1 - wrong address %h, expected 0x200", dwb_adr_o);
      end
      dwb_dat_i = 8'h22;
      wait_for_dmem(0);
      test_count++;
    end
  endtask

  // Task: Test post-decrement FSR2
  task test_postdec_fsr2();
    begin
      // Set FSR2 to 0x300
      // MOVLW 0x03
      iwb_dat_i = 16'b0000_1110_0000_0011;
      @(negedge clk_i);
      wait_for_ifetch();
      // MOVWF FSR2H
      iwb_dat_i = 16'b0000_0010_1110_1010;
      @(negedge clk_i);
      wait_for_ifetch();
      wait_for_dmem(1);
      // MOVLW 0x00
      iwb_dat_i = 16'b0000_1110_0000_0000;
      @(negedge clk_i);
      wait_for_ifetch();
      // MOVWF FSR2L
      iwb_dat_i = 16'b0000_0010_1110_1001;
      @(negedge clk_i);
      wait_for_ifetch();
      wait_for_dmem(1);
      // Now access POSTDEC2
      // MOVF POSTDEC2, W
      iwb_dat_i = 16'b0010_1101_1110_1101;
      @(negedge clk_i);
      wait_for_ifetch();
      // Check address - should be 0x300 (post-decrement)
      if (dwb_adr_o !== 12'h300) begin
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] postdec_fsr2 - wrong address %h, expected 0x300", dwb_adr_o);
      end
      dwb_dat_i = 8'h33;
      wait_for_dmem(0);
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
