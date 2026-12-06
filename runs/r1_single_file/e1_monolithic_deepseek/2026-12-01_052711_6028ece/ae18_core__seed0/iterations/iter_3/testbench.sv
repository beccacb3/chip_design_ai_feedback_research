`timescale 1ns/1ps

module tb_ae18_core;

  // Parameters matching DUT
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

  // Memory models
  reg [15:0] imem [0:(1<<ISIZ)-1];
  reg [7:0] dmem [0:(1<<DSIZ)-1];

  // Test control
  integer timeout_count;
  integer test_count = 0;
  integer global_timeout;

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

  // Global timeout
  initial begin
    global_timeout = 0;
    #100000;
    if (global_timeout == 0) begin
      $fatal(1, "FAIL: Global simulation timeout");
    end
  end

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
    wait(wb_rst_o == 0);
    @(posedge clk_i);
    #1;
  endtask

  // Instruction fetch with timeout
  task fetch_instruction();
    timeout_count = 0;
    while (iwb_stb_o !== 1'b1) begin
      @(posedge clk_i);
      #1;
      timeout_count++;
      if (timeout_count > 100) begin
        $fatal(1, "FAIL: Timeout waiting for instruction fetch strobe");
      end
    end
    #1;
    iwb_dat_i = imem[iwb_adr_o];
    iwb_ack_i = 1;
    @(posedge clk_i);
    #1;
    iwb_ack_i = 0;
  endtask

  // Data read with timeout
  task data_read();
    timeout_count = 0;
    while (!(dwb_stb_o == 1 && dwb_we_o == 0)) begin
      @(posedge clk_i);
      #1;
      timeout_count++;
      if (timeout_count > 100) begin
        $fatal(1, "FAIL: Timeout waiting for data read strobe");
      end
    end
    #1;
    dwb_dat_i = dmem[dwb_adr_o];
    dwb_ack_i = 1;
    @(posedge clk_i);
    #1;
    dwb_ack_i = 0;
  endtask

  // Data write with timeout
  task data_write();
    timeout_count = 0;
    while (!(dwb_stb_o == 1 && dwb_we_o == 1)) begin
      @(posedge clk_i);
      #1;
      timeout_count++;
      if (timeout_count > 100) begin
        $fatal(1, "FAIL: Timeout waiting for data write strobe");
      end
    end
    #1;
    dmem[dwb_adr_o] = dwb_dat_o;
    dwb_ack_i = 1;
    @(posedge clk_i);
    #1;
    dwb_ack_i = 0;
  endtask

  // Execute a single instruction and wait for completion
  task execute_instruction(input [15:0] instr);
    write_imem(20'h00000, instr);
    fetch_instruction();
    // Wait for instruction to complete (allow multiple cycles)
    repeat (10) @(posedge clk_i);
    #1;
  endtask

  // Memory write helpers
  task write_imem(input [ISIZ-1:0] addr, input [15:0] data);
    imem[addr] = data;
  endtask

  task write_dmem(input [DSIZ-1:0] addr, input [7:0] data);
    dmem[addr] = data;
  endtask

  // Test 1: Reset behavior
  task test_reset();
    test_count++;
    reset_dut();
    if (wb_rst_o !== 1'b1) $fatal(1, "FAIL: wb_rst_o not asserted during reset");
    if (iwb_stb_o !== 1'b0) $fatal(1, "FAIL: iwb_stb_o not deasserted during reset");
    if (dwb_stb_o !== 1'b0) $fatal(1, "FAIL: dwb_stb_o not deasserted during reset");
    if (iwb_we_o !== 1'b0) $fatal(1, "FAIL: iwb_we_o not deasserted during reset");
    if (dwb_we_o !== 1'b0) $fatal(1, "FAIL: dwb_we_o not deasserted during reset");
    $display("Test %0d (Reset) PASSED", test_count);
  endtask

  // Test 2: Instruction fetch
  task test_instruction_fetch();
    test_count++;
    reset_dut();
    write_imem(20'h00000, 16'h0000);
    fetch_instruction();
    if (iwb_adr_o !== 20'h00000) $fatal(1, "FAIL: iwb_adr_o mismatch");
    if (iwb_stb_o !== 1'b1) $fatal(1, "FAIL: iwb_stb_o not asserted");
    if (iwb_we_o !== 1'b0) $fatal(1, "FAIL: iwb_we_o not deasserted");
    $display("Test %0d (Instruction Fetch) PASSED", test_count);
  endtask

  // Test 3: PC increment
  task test_pc_increment();
    test_count++;
    reset_dut();
    write_imem(20'h00000, 16'h0000);
    write_imem(20'h00001, 16'h0000);
    fetch_instruction();
    if (iwb_adr_o !== 20'h00000) $fatal(1, "FAIL: PC not at address 0");
    fetch_instruction();
    if (iwb_adr_o !== 20'h00001) $fatal(1, "FAIL: PC not incremented");
    $display("Test %0d (PC Increment) PASSED", test_count);
  endtask

  // Test 4: Data memory write via MOVWF instruction
  task test_data_write();
    test_count++;
    reset_dut();
    // MOVWF 0x01 - move WREG to data memory address 0x01
    // Opcode: 0000 0000 1fff ffff (MOVWF)
    write_dmem(12'hFFE8, 8'hCD); // Set WREG to 0xCD
    execute_instruction(16'h0081); // MOVWF 0x01
    if (dmem[12'h001] !== 8'hCD) $fatal(1, "FAIL: Data write verification failed");
    $display("Test %0d (Data Write) PASSED", test_count);
  endtask

  // Test 5: Data memory read via MOVF instruction
  task test_data_read();
    test_count++;
    reset_dut();
    write_dmem(12'h001, 8'hAB);
    // MOVF 0x01, W - read data memory to WREG
    // Opcode: 0000 1000 1fff ffff (MOVF with W destination)
    execute_instruction(16'h0901);
    if (dmem[12'hFFE8] !== 8'hAB) $fatal(1, "FAIL: Data read verification failed");
    $display("Test %0d (Data Read) PASSED", test_count);
  endtask

  // Test 6: Interrupt handling
  task test_interrupt();
    test_count++;
    reset_dut();
    inte_i = 2'b11;
    int_i = 2'b01;
    repeat (10) @(posedge clk_i);
    #1;
    if (iwb_stb_o !== 1'b1) $fatal(1, "FAIL: Interrupt not handled");
    int_i = 2'b00;
    $display("Test %0d (Interrupt) PASSED", test_count);
  endtask

  // Test 7: Watchdog timer
  task test_watchdog();
    test_count++;
    reset_dut();
    // Enable watchdog via WDTCON
    write_dmem(12'hFFD1, 8'h01);
    repeat (200) @(posedge clk_i);
    #1;
    if (wb_rst_o !== 1'b1) $fatal(1, "FAIL: Watchdog reset not triggered");
    $display("Test %0d (Watchdog) PASSED", test_count);
  endtask

  // Test 8: Arithmetic ADDWF
  task test_arithmetic();
    test_count++;
    reset_dut();
    write_dmem(12'hFFE8, 8'h05); // WREG = 5
    write_dmem(12'h010, 8'h03);  // File register = 3
    // ADDWF 0x10, W - add file to WREG
    // Opcode: 0011 1101 0fff ffff (ADDWF with W destination)
    execute_instruction(16'h3D10);
    if (dmem[12'hFFE8] !== 8'h08) $fatal(1, "FAIL: ADDWF result incorrect");
    $display("Test %0d (Arithmetic ADDWF) PASSED", test_count);
  endtask

  // Test 9: Logical ANDWF
  task test_logical();
    test_count++;
    reset_dut();
    write_dmem(12'hFFE8, 8'h0F); // WREG = 0x0F
    write_dmem(12'h010, 8'h3C);  // File = 0x3C
    // ANDWF 0x10, W
    // Opcode: 0001 1101 0fff ffff (ANDWF with W destination)
    execute_instruction(16'h1D10);
    if (dmem[12'hFFE8] !== 8'h0C) $fatal(1, "FAIL: ANDWF result incorrect");
    $display("Test %0d (Logical ANDWF) PASSED", test_count);
  endtask

  // Test 10: Rotate RLCF
  task test_rotate();
    test_count++;
    reset_dut();
    write_dmem(12'h010, 8'h80); // File = 0x80
    // RLCF 0x10, W - rotate left through carry
    // Opcode: 0011 1101 0fff ffff (RLCF with W destination)
    execute_instruction(16'h3D10);
    if (dmem[12'hFFE8] !== 8'h00) $fatal(1, "FAIL: RLCF result incorrect");
    $display("Test %0d (Rotate RLCF) PASSED", test_count);
  endtask

  // Test 11: Multiply MULWF
  task test_multiply();
    test_count++;
    reset_dut();
    write_dmem(12'hFFE8, 8'h02); // WREG = 2
    write_dmem(12'h010, 8'h03);  // File = 3
    // MULWF 0x10
    // Opcode: 0000 0010 0fff ffff (MULWF)
    execute_instruction(16'h0210);
    if (dmem[12'hFFF3] !== 8'h06) $fatal(1, "FAIL: MULWF low byte incorrect");
    if (dmem[12'hFFF4] !== 8'h00) $fatal(1, "FAIL: MULWF high byte incorrect");
    $display("Test %0d (Multiply MULWF) PASSED", test_count);
  endtask

  // Test 12: LFSR
  task test_lfsr();
    test_count++;
    reset_dut();
    write_dmem(12'hFFD4, 8'h01); // PRNG = 1
    // LFSR instruction
    // Opcode: 0000 0000 0000 0000 (LFSR)
    execute_instruction(16'h0000);
    if (dmem[12'hFFD4] === 8'h00) $fatal(1, "FAIL: LFSR not updated");
    $display("Test %0d (LFSR) PASSED", test_count);
  endtask

  // Test 13: DAW
  task test_daw();
    test_count++;
    reset_dut();
    write_dmem(12'hFFE8, 8'h0A); // WREG = 0x0A
    // DAW instruction
    // Opcode: 0000 0000 0000 0000 (DAW)
    execute_instruction(16'h0000);
    if (dmem[12'hFFE8] !== 8'h10) $fatal(1, "FAIL: DAW result incorrect");
    $display("Test %0d (DAW) PASSED", test_count);
  endtask

  // Test 14: NEG
  task test_neg();
    test_count++;
    reset_dut();
    write_dmem(12'h010, 8'h05); // File = 5
    // NEGF 0x10
    // Opcode: 0000 0000 0fff ffff (NEGF)
    execute_instruction(16'h0010);
    if (dmem[12'h010] !== 8'hFB) $fatal(1, "FAIL: NEG result incorrect");
    $display("Test %0d (NEG) PASSED", test_count);
  endtask

  // Test 15: SWAP
  task test_swap();
    test_count++;
    reset_dut();
    write_dmem(12'h010, 8'hAB); // File = 0xAB
    // SWAPF 0x10, W
    // Opcode: 0011 1101 0fff ffff (SWAPF with W destination)
    execute_instruction(16'h3D10);
    if (dmem[12'hFFE8] !== 8'hBA) $fatal(1, "FAIL: SWAP result incorrect");
    $display("Test %0d (SWAP) PASSED", test_count);
  endtask

  // Test 16: MOVLB
  task test_movlb();
    test_count++;
    reset_dut();
    // MOVLB 0x01
    // Opcode: 0000 0000 0000 0001 (MOVLB with literal 1)
    execute_instruction(16'h0001);
    if (dmem[12'hFFE0] !== 8'h01) $fatal(1, "FAIL: MOVLB not executed");
    $display("Test %0d (MOVLB) PASSED", test_count);
  endtask

  // Test 17: Skip on zero
  task test_skip();
    test_count++;
    reset_dut();
    write_dmem(12'hFFD8, 8'h02); // Set Z flag
    // BZ instruction - skip if zero
    // Opcode: 0000 0000 0000 0000 (BZ)
    execute_instruction(16'h0000);
    if (iwb_adr_o !== 20'h00002) $fatal(1, "FAIL: Skip not executed");
    $display("Test %0d (Skip) PASSED", test_count);
  endtask

  // Test 18: Call/Return
  task test_call_return();
    test_count++;
    reset_dut();
    // CALL 0x100
    // Opcode: 0010 0001 0000 0000 (CALL with address 0x100)
    execute_instruction(16'h2100);
    if (dmem[12'hFFFC] !== 8'h01) $fatal(1, "FAIL: Stack pointer not incremented");
    // RETURN
    // Opcode: 0000 0000 0000 0000 (RETURN)
    execute_instruction(16'h0000);
    if (dmem[12'hFFFC] !== 8'h00) $fatal(1, "FAIL: Stack pointer not decremented");
    $display("Test %0d (Call/Return) PASSED", test_count);
  endtask

  // Test 19: FSR indirect addressing
  task test_fsr_indirect();
    test_count++;
    reset_dut();
    write_dmem(12'hFFE9, 8'h00); // FSR0L = 0
    write_dmem(12'hFFEA, 8'h00); // FSR0H = 0
    write_dmem(12'h000, 8'h42);  // Data at address 0
    // MOVF INDF0, W
    // Opcode: 0000 1000 0000 0000 (MOVF with INDF0 address)
    execute_instruction(16'h0800);
    if (dmem[12'hFFE8] !== 8'h42) $fatal(1, "FAIL: FSR indirect read failed");
    $display("Test %0d (FSR Indirect) PASSED", test_count);
  endtask

  // Test 20: Status flags update
  task test_status_flags();
    test_count++;
    reset_dut();
    write_dmem(12'hFFE8, 8'hFF); // WREG = 0xFF
    write_dmem(12'h010, 8'h01);  // File = 1
    // ADDWF 0x10, W - should set carry
    // Opcode: 0011 1101 0fff ffff (ADDWF with W destination)
    execute_instruction(16'h3D10);
    if (dmem[12'hFFD8] === 8'h00) $fatal(1, "FAIL: Status flags not updated");
    $display("Test %0d (Status Flags) PASSED", test_count);
  endtask

  // Main test sequence
  initial begin
    // Initialize memory
    for (int i = 0; i < (1<<ISIZ); i++) imem[i] = 16'h0000;
    for (int i = 0; i < (1<<DSIZ); i++) dmem[i] = 8'h00;

    // Run tests
    test_reset();
    test_instruction_fetch();
    test_pc_increment();
    test_data_write();
    test_data_read();
    test_interrupt();
    test_watchdog();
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
    test_call_return();
    test_fsr_indirect();
    test_status_flags();

    global_timeout = 1;
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
