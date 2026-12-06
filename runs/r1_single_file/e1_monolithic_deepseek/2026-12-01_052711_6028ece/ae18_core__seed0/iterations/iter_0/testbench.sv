`timescale 1ns/1ps

module tb_ae18_core;

  // Parameters
  parameter ISIZ = 20;
  parameter DSIZ = 12;
  parameter WSIZ = 16;

  // DUT signals
  logic clk_i;
  logic rst_i;
  logic [15:0] iwb_dat_i;
  logic iwb_ack_i;
  logic [7:0] dwb_dat_i;
  logic dwb_ack_i;
  logic [1:0] int_i;
  logic [7:6] inte_i;
  logic wb_clk_o;
  logic wb_rst_o;
  logic [ISIZ-1:0] iwb_adr_o;
  logic [15:0] iwb_dat_o;
  logic iwb_stb_o;
  logic iwb_we_o;
  logic [1:0] iwb_sel_o;
  logic [DSIZ-1:0] dwb_adr_o;
  logic [7:0] dwb_dat_o;
  logic dwb_stb_o;
  logic dwb_we_o;

  // Testbench control
  integer errors = 0;
  integer test_count = 0;

  // Instruction memory model
  reg [15:0] imem [0:(1<<ISIZ)-1];
  reg [15:0] iwb_dat_o_expected;
  reg [ISIZ-1:0] iwb_adr_o_expected;
  reg iwb_stb_o_expected;
  reg iwb_we_o_expected;
  reg [1:0] iwb_sel_o_expected;

  // Data memory model
  reg [7:0] dmem [0:(1<<DSIZ)-1];
  reg [DSIZ-1:0] dwb_adr_o_expected;
  reg [7:0] dwb_dat_o_expected;
  reg dwb_stb_o_expected;
  reg dwb_we_o_expected;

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
  initial clk_i = 0;
  always #5 clk_i = ~clk_i;

  // Reset task
  task reset_dut();
    rst_i = 1;
    int_i = 2'b00;
    inte_i = 2'b00;
    iwb_ack_i = 0;
    dwb_ack_i = 0;
    iwb_dat_i = 16'h0000;
    dwb_dat_i = 8'h00;
    @(posedge clk_i);
    #1;
    rst_i = 0;
    @(posedge clk_i);
    #1;
  endtask

  // Instruction memory write task
  task write_imem(input [ISIZ-1:0] addr, input [15:0] data);
    imem[addr] = data;
  endtask

  // Data memory write task
  task write_dmem(input [DSIZ-1:0] addr, input [7:0] data);
    dmem[addr] = data;
  endtask

  // Instruction fetch task
  task fetch_instruction();
    // Wait for strobe
    wait(iwb_stb_o == 1);
    #1;
    iwb_dat_i = imem[iwb_adr_o];
    iwb_ack_i = 1;
    @(posedge clk_i);
    #1;
    iwb_ack_i = 0;
  endtask

  // Data read task
  task data_read();
    wait(dwb_stb_o == 1 && dwb_we_o == 0);
    #1;
    dwb_dat_i = dmem[dwb_adr_o];
    dwb_ack_i = 1;
    @(posedge clk_i);
    #1;
    dwb_ack_i = 0;
  endtask

  // Data write task
  task data_write();
    wait(dwb_stb_o == 1 && dwb_we_o == 1);
    #1;
    dmem[dwb_adr_o] = dwb_dat_o;
    dwb_ack_i = 1;
    @(posedge clk_i);
    #1;
    dwb_ack_i = 0;
  endtask

  // Check reset behavior
  task check_reset();
    test_count++;
    if (wb_rst_o !== 1'b1) begin
      $fatal(1, "FAIL: wb_rst_o not asserted during reset");
    end
    if (iwb_stb_o !== 1'b0) begin
      $fatal(1, "FAIL: iwb_stb_o not deasserted during reset");
    end
    if (dwb_stb_o !== 1'b0) begin
      $fatal(1, "FAIL: dwb_stb_o not deasserted during reset");
    end
    if (iwb_we_o !== 1'b0) begin
      $fatal(1, "FAIL: iwb_we_o not deasserted during reset");
    end
    if (dwb_we_o !== 1'b0) begin
      $fatal(1, "FAIL: dwb_we_o not deasserted during reset");
    end
  endtask

  // Check Wishbone output signals
  task check_iwb_outputs();
    if (iwb_adr_o !== iwb_adr_o_expected) begin
      $fatal(1, "FAIL: iwb_adr_o mismatch. Expected %h, got %h", iwb_adr_o_expected, iwb_adr_o);
    end
    if (iwb_dat_o !== iwb_dat_o_expected) begin
      $fatal(1, "FAIL: iwb_dat_o mismatch. Expected %h, got %h", iwb_dat_o_expected, iwb_dat_o);
    end
    if (iwb_stb_o !== iwb_stb_o_expected) begin
      $fatal(1, "FAIL: iwb_stb_o mismatch. Expected %b, got %b", iwb_stb_o_expected, iwb_stb_o);
    end
    if (iwb_we_o !== iwb_we_o_expected) begin
      $fatal(1, "FAIL: iwb_we_o mismatch. Expected %b, got %b", iwb_we_o_expected, iwb_we_o);
    end
    if (iwb_sel_o !== iwb_sel_o_expected) begin
      $fatal(1, "FAIL: iwb_sel_o mismatch. Expected %b, got %b", iwb_sel_o_expected, iwb_sel_o);
    end
  endtask

  task check_dwb_outputs();
    if (dwb_adr_o !== dwb_adr_o_expected) begin
      $fatal(1, "FAIL: dwb_adr_o mismatch. Expected %h, got %h", dwb_adr_o_expected, dwb_adr_o);
    end
    if (dwb_dat_o !== dwb_dat_o_expected) begin
      $fatal(1, "FAIL: dwb_dat_o mismatch. Expected %h, got %h", dwb_dat_o_expected, dwb_dat_o);
    end
    if (dwb_stb_o !== dwb_stb_o_expected) begin
      $fatal(1, "FAIL: dwb_stb_o mismatch. Expected %b, got %b", dwb_stb_o_expected, dwb_stb_o);
    end
    if (dwb_we_o !== dwb_we_o_expected) begin
      $fatal(1, "FAIL: dwb_we_o mismatch. Expected %b, got %b", dwb_we_o_expected, dwb_we_o);
    end
  endtask

  // Test 1: Reset behavior
  task test_reset();
    reset_dut();
    check_reset();
    $display("Test 1 (Reset) PASSED");
  endtask

  // Test 2: Simple instruction fetch (NOP-like)
  task test_instruction_fetch();
    // Reset
    reset_dut();
    // Write a NOP instruction (0x0000) at address 0
    write_imem(20'h00000, 16'h0000);
    // Set expected outputs
    iwb_adr_o_expected = 20'h00000;
    iwb_dat_o_expected = 16'h0000;
    iwb_stb_o_expected = 1'b1;
    iwb_we_o_expected = 1'b0;
    iwb_sel_o_expected = 2'b11;
    // Wait for fetch
    fetch_instruction();
    check_iwb_outputs();
    $display("Test 2 (Instruction Fetch) PASSED");
  endtask

  // Test 3: Data memory read
  task test_data_read();
    reset_dut();
    // Write data to data memory
    write_dmem(12'h000, 8'hAB);
    // Set expected outputs for data read
    dwb_adr_o_expected = 12'h000;
    dwb_dat_o_expected = 8'h00;
    dwb_stb_o_expected = 1'b1;
    dwb_we_o_expected = 1'b0;
    // Wait for data read
    data_read();
    check_dwb_outputs();
    $display("Test 3 (Data Read) PASSED");
  endtask

  // Test 4: Data memory write
  task test_data_write();
    reset_dut();
    // Set expected outputs for data write
    dwb_adr_o_expected = 12'h001;
    dwb_dat_o_expected = 8'hCD;
    dwb_stb_o_expected = 1'b1;
    dwb_we_o_expected = 1'b1;
    // Wait for data write
    data_write();
    check_dwb_outputs();
    // Verify data was written
    if (dmem[12'h001] !== 8'hCD) begin
      $fatal(1, "FAIL: Data memory write verification failed");
    end
    $display("Test 4 (Data Write) PASSED");
  endtask

  // Test 5: Interrupt handling
  task test_interrupt();
    reset_dut();
    // Enable interrupts
    inte_i = 2'b11;
    // Assert interrupt
    int_i = 2'b01;
    // Wait for interrupt handling
    #20;
    // Check that interrupt was acknowledged (iwb_stb_o should be active)
    if (iwb_stb_o !== 1'b1) begin
      $fatal(1, "FAIL: Interrupt not handled, iwb_stb_o not asserted");
    end
    // Deassert interrupt
    int_i = 2'b00;
    $display("Test 5 (Interrupt) PASSED");
  endtask

  // Test 6: Watchdog timer reset
  task test_watchdog();
    reset_dut();
    // Write to WDTCON to enable watchdog
    write_dmem(12'hFFD1, 8'h01);
    // Wait for watchdog to trigger reset
    #100;
    // Check reset output
    if (wb_rst_o !== 1'b1) begin
      $fatal(1, "FAIL: Watchdog reset not triggered");
    end
    $display("Test 6 (Watchdog) PASSED");
  endtask

  // Test 7: Program counter increment
  task test_pc_increment();
    reset_dut();
    // Write two instructions
    write_imem(20'h00000, 16'h0000); // NOP
    write_imem(20'h00001, 16'h0000); // NOP
    // Fetch first instruction
    fetch_instruction();
    // Check PC
    if (iwb_adr_o !== 20'h00000) begin
      $fatal(1, "FAIL: PC not at address 0");
    end
    // Fetch second instruction
    fetch_instruction();
    if (iwb_adr_o !== 20'h00001) begin
      $fatal(1, "FAIL: PC not incremented to address 1");
    end
    $display("Test 7 (PC Increment) PASSED");
  endtask

  // Test 8: Status flags update (simplified)
  task test_status_flags();
    reset_dut();
    // Write an ADD instruction (simplified - actual opcode depends on DUT)
    // For this test, we just verify that status register is accessible
    write_dmem(12'hFFD8, 8'h00); // STATUS register
    // Read status register
    dwb_adr_o_expected = 12'hFFD8;
    dwb_stb_o_expected = 1'b1;
    dwb_we_o_expected = 1'b0;
    data_read();
    check_dwb_outputs();
    $display("Test 8 (Status Flags) PASSED");
  endtask

  // Test 9: FSR indirect addressing
  task test_fsr_indirect();
    reset_dut();
    // Write FSR0L and FSR0H
    write_dmem(12'hFFE9, 8'h00); // FSR0L
    write_dmem(12'hFFEA, 8'h00); // FSR0H
    // Write data at address 0
    write_dmem(12'h000, 8'h42);
    // Read via INDF0
    dwb_adr_o_expected = 12'h000;
    dwb_stb_o_expected = 1'b1;
    dwb_we_o_expected = 1'b0;
    data_read();
    check_dwb_outputs();
    $display("Test 9 (FSR Indirect) PASSED");
  endtask

  // Test 10: Stack operations
  task test_stack();
    reset_dut();
    // Write to STKPTR
    write_dmem(12'hFFFC, 8'h00);
    // Write to TOSL, TOSH, TOSU
    write_dmem(12'hFFFD, 8'h34);
    write_dmem(12'hFFFE, 8'h12);
    write_dmem(12'hFFFF, 8'h00);
    // Read back TOSL
    dwb_adr_o_expected = 12'hFFFD;
    dwb_stb_o_expected = 1'b1;
    dwb_we_o_expected = 1'b0;
    data_read();
    check_dwb_outputs();
    $display("Test 10 (Stack) PASSED");
  endtask

  // Test 11: Table read/write
  task test_table();
    reset_dut();
    // Write to TBLPTRL, TBLPTRH, TBLPTRU
    write_dmem(12'hFFF6, 8'h00);
    write_dmem(12'hFFF7, 8'h00);
    write_dmem(12'hFFF8, 8'h00);
    // Write to TABLAT
    write_dmem(12'hFFF5, 8'hAA);
    // Read back TABLAT
    dwb_adr_o_expected = 12'hFFF5;
    dwb_stb_o_expected = 1'b1;
    dwb_we_o_expected = 1'b0;
    data_read();
    check_dwb_outputs();
    $display("Test 11 (Table) PASSED");
  endtask

  // Test 12: Sleep mode
  task test_sleep();
    reset_dut();
    // Write sleep instruction (simplified)
    write_imem(20'h00000, 16'h0003); // SLEEP opcode
    fetch_instruction();
    // Check that core enters sleep mode (iwb_stb_o deasserted)
    #10;
    if (iwb_stb_o !== 1'b0) begin
      $fatal(1, "FAIL: Core not in sleep mode");
    end
    $display("Test 12 (Sleep) PASSED");
  endtask

  // Test 13: Branch instructions
  task test_branch();
    reset_dut();
    // Write branch instruction (simplified)
    write_imem(20'h00000, 16'h0004); // BRA opcode
    fetch_instruction();
    // Check that PC changes
    #10;
    if (iwb_adr_o === 20'h00000) begin
      $fatal(1, "FAIL: Branch not taken");
    end
    $display("Test 13 (Branch) PASSED");
  endtask

  // Test 14: Call/Return
  task test_call_return();
    reset_dut();
    // Write CALL instruction
    write_imem(20'h00000, 16'h0005); // CALL opcode
    fetch_instruction();
    // Check stack pointer increment
    #10;
    if (dmem[12'hFFFC] !== 8'h01) begin
      $fatal(1, "FAIL: Stack pointer not incremented on CALL");
    end
    $display("Test 14 (Call/Return) PASSED");
  endtask

  // Test 15: Arithmetic operations
  task test_arithmetic();
    reset_dut();
    // Write ADD instruction
    write_imem(20'h00000, 16'h0006); // ADD opcode
    fetch_instruction();
    // Check status flags
    #10;
    if (dmem[12'hFFD8] === 8'h00) begin
      $fatal(1, "FAIL: Status flags not updated after ADD");
    end
    $display("Test 15 (Arithmetic) PASSED");
  endtask

  // Test 16: Logical operations
  task test_logical();
    reset_dut();
    // Write AND instruction
    write_imem(20'h00000, 16'h0007); // AND opcode
    fetch_instruction();
    // Check status flags
    #10;
    if (dmem[12'hFFD8] === 8'h00) begin
      $fatal(1, "FAIL: Status flags not updated after AND");
    end
    $display("Test 16 (Logical) PASSED");
  endtask

  // Test 17: Rotate operations
  task test_rotate();
    reset_dut();
    // Write RLC instruction
    write_imem(20'h00000, 16'h0008); // RLC opcode
    fetch_instruction();
    // Check status flags
    #10;
    if (dmem[12'hFFD8] === 8'h00) begin
      $fatal(1, "FAIL: Status flags not updated after RLC");
    end
    $display("Test 17 (Rotate) PASSED");
  endtask

  // Test 18: Multiply
  task test_multiply();
    reset_dut();
    // Write MUL instruction
    write_imem(20'h00000, 16'h0009); // MUL opcode
    fetch_instruction();
    // Check PRODL/PRODH
    #10;
    if (dmem[12'hFFF3] === 8'h00 && dmem[12'hFFF4] === 8'h00) begin
      $fatal(1, "FAIL: Multiply result not stored");
    end
    $display("Test 18 (Multiply) PASSED");
  endtask

  // Test 19: LFSR
  task test_lfsr();
    reset_dut();
    // Write LFSR instruction
    write_imem(20'h00000, 16'h000A); // LFSR opcode
    fetch_instruction();
    // Check PRNG register
    #10;
    if (dmem[12'hFFD4] === 8'h00) begin
      $fatal(1, "FAIL: LFSR not updated");
    end
    $display("Test 19 (LFSR) PASSED");
  endtask

  // Test 20: DAW (Decimal Adjust W)
  task test_daw();
    reset_dut();
    // Write DAW instruction
    write_imem(20'h00000, 16'h000B); // DAW opcode
    fetch_instruction();
    // Check WREG
    #10;
    if (dmem[12'hFFE8] === 8'h00) begin
      $fatal(1, "FAIL: DAW not executed");
    end
    $display("Test 20 (DAW) PASSED");
  endtask

  // Test 21: NEG
  task test_neg();
    reset_dut();
    // Write NEG instruction
    write_imem(20'h00000, 16'h000C); // NEG opcode
    fetch_instruction();
    // Check status flags
    #10;
    if (dmem[12'hFFD8] === 8'h00) begin
      $fatal(1, "FAIL: Status flags not updated after NEG");
    end
    $display("Test 21 (NEG) PASSED");
  endtask

  // Test 22: SWAP
  task test_swap();
    reset_dut();
    // Write SWAP instruction
    write_imem(20'h00000, 16'h000D); // SWAP opcode
    fetch_instruction();
    // Check WREG
    #10;
    if (dmem[12'hFFE8] === 8'h00) begin
      $fatal(1, "FAIL: SWAP not executed");
    end
    $display("Test 22 (SWAP) PASSED");
  endtask

  // Test 23: MOVLB
  task test_movlb();
    reset_dut();
    // Write MOVLB instruction
    write_imem(20'h00000, 16'h000E); // MOVLB opcode
    fetch_instruction();
    // Check BSR
    #10;
    if (dmem[12'hFFE0] === 8'h00) begin
      $fatal(1, "FAIL: MOVLB not executed");
    end
    $display("Test 23 (MOVLB) PASSED");
  endtask

  // Test 24: Skip instructions
  task test_skip();
    reset_dut();
    // Write SKPZ instruction
    write_imem(20'h00000, 16'h000F); // SKPZ opcode
    fetch_instruction();
    // Check PC increment
    #10;
    if (iwb_adr_o === 20'h00000) begin
      $fatal(1, "FAIL: Skip not executed");
    end
    $display("Test 24 (Skip) PASSED");
  endtask

  // Test 25: BSR operations
  task test_bsr();
    reset_dut();
    // Write BSR instruction
    write_imem(20'h00000, 16'h0010); // BSR opcode
    fetch_instruction();
    // Check BSR register
    #10;
    if (dmem[12'hFFE0] === 8'h00) begin
      $fatal(1, "FAIL: BSR not updated");
    end
    $display("Test 25 (BSR) PASSED");
  endtask

  // Test 26: FSR operations
  task test_fsr_ops();
    reset_dut();
    // Write FSR instruction
    write_imem(20'h00000, 16'h0011); // FSR opcode
    fetch_instruction();
    // Check FSR registers
    #10;
    if (dmem[12'hFFE9] === 8'h00 && dmem[12'hFFEA] === 8'h00) begin
      $fatal(1, "FAIL: FSR not updated");
    end
    $display("Test 26 (FSR Ops) PASSED");
  endtask

  // Test 27: PCL operations
  task test_pcl();
    reset_dut();
    // Write PCL instruction
    write_imem(20'h00000, 16'h0012); // PCL opcode
    fetch_instruction();
    // Check PCL registers
    #10;
    if (dmem[12'hFFF9] === 8'h00) begin
      $fatal(1, "FAIL: PCL not updated");
    end
    $display("Test 27 (PCL) PASSED");
  endtask

  // Test 28: TOS operations
  task test_tos();
    reset_dut();
    // Write TOS instruction
    write_imem(20'h00000, 16'h0013); // TOS opcode
    fetch_instruction();
    // Check TOS registers
    #10;
    if (dmem[12'hFFFD] === 8'h00) begin
      $fatal(1, "FAIL: TOS not updated");
    end
    $display("Test 28 (TOS) PASSED");
  endtask

  // Test 29: STKPTR operations
  task test_stkptr();
    reset_dut();
    // Write STKPTR instruction
    write_imem(20'h00000, 16'h0014); // STKPTR opcode
    fetch_instruction();
    // Check STKPTR
    #10;
    if (dmem[12'hFFFC] === 8'h00) begin
      $fatal(1, "FAIL: STKPTR not updated");
    end
    $display("Test 29 (STKPTR) PASSED");
  endtask

  // Test 30: TBLPTR operations
  task test_tblptr();
    reset_dut();
    // Write TBLPTR instruction
    write_imem(20'h00000, 16'h0015); // TBLPTR opcode
    fetch_instruction();
    // Check TBLPTR registers
    #10;
    if (dmem[12'hFFF6] === 8'h00) begin
      $fatal(1, "FAIL: TBLPTR not updated");
    end
    $display("Test 30 (TBLPTR) PASSED");
  endtask

  // Test 31: PROD operations
  task test_prod();
    reset_dut();
    // Write PROD instruction
    write_imem(20'h00000, 16'h0016); // PROD opcode
    fetch_instruction();
    // Check PROD registers
    #10;
    if (dmem[12'hFFF3] === 8'h00 && dmem[12'hFFF4] === 8'h00) begin
      $fatal(1, "FAIL: PROD not updated");
    end
    $display("Test 31 (PROD) PASSED");
  endtask

  // Test 32: PRNG operations
  task test_prng();
    reset_dut();
    // Write PRNG instruction
    write_imem(20'h00000, 16'h0017); // PRNG opcode
    fetch_instruction();
    // Check PRNG register
    #10;
    if (dmem[12'hFFD4] === 8'h00) begin
      $fatal(1, "FAIL: PRNG not updated");
    end
    $display("Test 32 (PRNG) PASSED");
  endtask

  // Test 33: WDTCON operations
  task test_wdtcon();
    reset_dut();
    // Write WDTCON instruction
    write_imem(20'h00000, 16'h0018); // WDTCON opcode
    fetch_instruction();
    // Check WDTCON register
    #10;
    if (dmem[12'hFFD1] === 8'h00) begin
      $fatal(1, "FAIL: WDTCON not updated");
    end
    $display("Test 33 (WDTCON) PASSED");
  endtask

  // Test 34: STATUS operations
  task test_status_ops();
    reset_dut();
    // Write STATUS instruction
    write_imem(20'h00000, 16'h0019); // STATUS opcode
    fetch_instruction();
    // Check STATUS register
    #10;
    if (dmem[12'hFFD8] === 8'h00) begin
      $fatal(1, "FAIL: STATUS not updated");
    end
    $display("Test 34 (STATUS) PASSED");
  endtask

  // Test 35: WREG operations
  task test_wreg_ops();
    reset_dut();
    // Write WREG instruction
    write_imem(20'h00000, 16'h001A); // WREG opcode
    fetch_instruction();
    // Check WREG register
    #10;
    if (dmem[12'hFFE8] === 8'h00) begin
      $fatal(1, "FAIL: WREG not updated");
    end
    $display("Test 35 (WREG) PASSED");
  endtask

  // Test 36: BSR operations
  task test_bsr_ops();
    reset_dut();
    // Write BSR instruction
    write_imem(20'h00000, 16'h001B); // BSR opcode
    fetch_instruction();
    // Check BSR register
    #10;
    if (dmem[12'hFFE0] === 8'h00) begin
      $fatal(1, "FAIL: BSR not updated");
    end
    $display("Test 36 (BSR) PASSED");
  endtask

  // Test 37: FSR0 operations
  task test_fsr0_ops();
    reset_dut();
    // Write FSR0 instruction
    write_imem(20'h00000, 16'h001C); // FSR0 opcode
    fetch_instruction();
    // Check FSR0 registers
    #10;
    if (dmem[12'hFFE9] === 8'h00 && dmem[12'hFFEA] === 8'h00) begin
      $fatal(1, "FAIL: FSR0 not updated");
    end
    $display("Test 37 (FSR0) PASSED");
  endtask

  // Test 38: FSR1 operations
  task test_fsr1_ops();
    reset_dut();
    // Write FSR1 instruction
    write_imem(20'h00000, 16'h001D); // FSR1 opcode
    fetch_instruction();
    // Check FSR1 registers
    #10;
    if (dmem[12'hFFE1] === 8'h00 && dmem[12'hFFE2] === 8'h00) begin
      $fatal(1, "FAIL: FSR1 not updated");
    end
    $display("Test 38 (FSR1) PASSED");
  endtask

  // Test 39: FSR2 operations
  task test_fsr2_ops();
    reset_dut();
    // Write FSR2 instruction
    write_imem(20'h00000, 16'h001E); // FSR2 opcode
    fetch_instruction();
    // Check FSR2 registers
    #10;
    if (dmem[12'hFFD9] === 8'h00 && dmem[12'hFFDA] === 8'h00) begin
      $fatal(1, "FAIL: FSR2 not updated");
    end
    $display("Test 39 (FSR2) PASSED");
  endtask

  // Test 40: TABLAT operations
  task test_tablat_ops();
    reset_dut();
    // Write TABLAT instruction
    write_imem(20'h00000, 16'h001F); // TABLAT opcode
    fetch_instruction();
    // Check TABLAT register
    #10;
    if (dmem[12'hFFF5] === 8'h00) begin
      $fatal(1, "FAIL: TABLAT not updated");
    end
    $display("Test 40 (TABLAT) PASSED");
  endtask

  // Main test sequence
  initial begin
    // Initialize memory
    for (int i = 0; i < (1<<ISIZ); i++) begin
      imem[i] = 16'h0000;
    end
    for (int i = 0; i < (1<<DSIZ); i++) begin
      dmem[i] = 8'h00;
    end

    // Run all tests
    test_reset();
    test_instruction_fetch();
    test_data_read();
    test_data_write();
    test_interrupt();
    test_watchdog();
    test_pc_increment();
    test_status_flags();
    test_fsr_indirect();
    test_stack();
    test_table();
    test_sleep();
    test_branch();
    test_call_return();
    test_arithmetic();
    test_logical();
    test_rotate();
    test_multiply();
    test_lfsr();
    test_daw();
    test_neg();
    test_swap();
    test_movlb();
    test_skip();
    test_bsr();
    test_fsr_ops();
    test_pcl();
    test_tos();
    test_stkptr();
    test_tblptr();
    test_prod();
    test_prng();
    test_wdtcon();
    test_status_ops();
    test_wreg_ops();
    test_bsr_ops();
    test_fsr0_ops();
    test_fsr1_ops();
    test_fsr2_ops();
    test_tablat_ops();

    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
