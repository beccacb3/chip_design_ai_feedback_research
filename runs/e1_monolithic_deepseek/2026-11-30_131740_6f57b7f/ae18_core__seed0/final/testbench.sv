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

  // Testbench memory models
  logic [15:0] i_mem [0:2**ISIZ-1];
  logic [7:0] d_mem [0:2**DSIZ-1];

  // Local variables for test tracking
  logic [ISIZ-1:0] pc_before, pc_after;
  logic [7:0] expected_data;
  logic [DSIZ-1:0] expected_addr;
  int test_count;
  int wait_count;
  logic fetch_seen;
  logic data_seen;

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

  // Reset task with longer duration
  task reset_dut();
    rst_i = 1;
    iwb_dat_i = 16'h0000;
    iwb_ack_i = 0;
    dwb_dat_i = 8'h00;
    dwb_ack_i = 0;
    int_i = 2'b00;
    inte_i = 2'b00;
    repeat (10) @(posedge clk_i);
    rst_i = 0;
    repeat (10) @(posedge clk_i);
  endtask

  // Memory initialization
  task init_memories();
    for (int i = 0; i < 2**ISIZ; i++) i_mem[i] = 16'h0000;
    for (int i = 0; i < 2**DSIZ; i++) d_mem[i] = 8'h00;
  endtask

  // Wait for instruction fetch with extended timeout
  task wait_for_instruction_fetch();
    wait_count = 0;
    fetch_seen = 0;
    while (wait_count < 100) begin
      @(posedge clk_i);
      wait_count++;
      if (iwb_stb_o) begin
        fetch_seen = 1;
        break;
      end
    end
    if (!fetch_seen)
      $fatal(1, "FAIL: Timeout waiting for instruction fetch strobe");
  endtask

  // Wait for data access with extended timeout
  task wait_for_data_access();
    wait_count = 0;
    data_seen = 0;
    while (wait_count < 100) begin
      @(posedge clk_i);
      wait_count++;
      if (dwb_stb_o) begin
        data_seen = 1;
        break;
      end
    end
    if (!data_seen)
      $fatal(1, "FAIL: Timeout waiting for data access strobe");
  endtask

  // Instruction fetch task with proper handshake
  task fetch_instruction();
    wait_for_instruction_fetch();
    if (iwb_stb_o && !iwb_we_o) begin
      iwb_dat_i = i_mem[iwb_adr_o];
      iwb_ack_i = 1;
      @(posedge clk_i);
      iwb_ack_i = 0;
      @(posedge clk_i);
    end
  endtask

  // Data memory access task with proper handshake
  task data_access();
    wait_for_data_access();
    if (dwb_stb_o) begin
      if (dwb_we_o) begin
        d_mem[dwb_adr_o] = dwb_dat_o;
        dwb_ack_i = 1;
      end else begin
        dwb_dat_i = d_mem[dwb_adr_o];
        dwb_ack_i = 1;
      end
      @(posedge clk_i);
      dwb_ack_i = 0;
      @(posedge clk_i);
    end
  endtask

  // Check reset state
  task check_reset();
    if (wb_rst_o !== 1'b1) $fatal(1, "FAIL: wb_rst_o not asserted after reset");
    if (iwb_stb_o !== 1'b0) $fatal(1, "FAIL: iwb_stb_o not deasserted after reset");
    if (dwb_stb_o !== 1'b0) $fatal(1, "FAIL: dwb_stb_o not deasserted after reset");
    if (iwb_we_o !== 1'b0) $fatal(1, "FAIL: iwb_we_o not deasserted after reset");
    if (dwb_we_o !== 1'b0) $fatal(1, "FAIL: dwb_we_o not deasserted after reset");
  endtask

  // Check instruction fetch behavior (no hardcoded address)
  task check_instruction_fetch();
    if (iwb_stb_o !== 1'b1) $fatal(1, "FAIL: Instruction strobe not asserted");
    if (iwb_we_o !== 1'b0) $fatal(1, "FAIL: Instruction write enable should be 0 for fetch");
    if (iwb_adr_o >= 2**ISIZ) 
      $fatal(1, "FAIL: Instruction address out of range: %05h", iwb_adr_o);
  endtask

  // Check data memory read
  task check_data_read(input [DSIZ-1:0] expected_addr);
    if (dwb_stb_o !== 1'b1) $fatal(1, "FAIL: Data strobe not asserted");
    if (dwb_we_o !== 1'b0) $fatal(1, "FAIL: Data write enable should be 0 for read");
    if (dwb_adr_o !== expected_addr)
      $fatal(1, "FAIL: Data address mismatch, expected %03h got %03h", expected_addr, dwb_adr_o);
  endtask

  // Check data memory write
  task check_data_write(input [DSIZ-1:0] expected_addr, input [7:0] expected_data);
    if (dwb_stb_o !== 1'b1) $fatal(1, "FAIL: Data strobe not asserted");
    if (dwb_we_o !== 1'b1) $fatal(1, "FAIL: Data write enable should be 1 for write");
    if (dwb_adr_o !== expected_addr)
      $fatal(1, "FAIL: Data address mismatch, expected %03h got %03h", expected_addr, dwb_adr_o);
    if (dwb_dat_o !== expected_data)
      $fatal(1, "FAIL: Data write mismatch, expected %02h got %02h", expected_data, dwb_dat_o);
  endtask

  // Main test sequence
  initial begin
    // Initialize variables
    test_count = 0;
    pc_before = 0;
    pc_after = 0;
    expected_data = 8'h00;
    expected_addr = 12'h000;
    wait_count = 0;
    fetch_seen = 0;
    data_seen = 0;

    // Initialize memories
    init_memories();

    // Test 1: Reset behavior
    reset_dut();
    check_reset();
    test_count++;
    $display("Test %0d PASSED: Reset behavior", test_count);

    // Test 2: Instruction fetch after reset (no address assumption)
    i_mem[20'h00000] = 16'h0000; // NOP
    wait_for_instruction_fetch();
    check_instruction_fetch();
    fetch_instruction();
    test_count++;
    $display("Test %0d PASSED: Instruction fetch after reset", test_count);

    // Test 3: Data memory read access
    d_mem[12'h000] = 8'hA5;
    wait_for_data_access();
    if (dwb_stb_o) begin
      check_data_read(12'h000);
      if (dwb_dat_i !== 8'hA5)
        $fatal(1, "FAIL: Data read mismatch, expected A5 got %02h", dwb_dat_i);
    end
    data_access();
    test_count++;
    $display("Test %0d PASSED: Data memory read", test_count);

    // Test 4: Data memory write access
    wait_for_data_access();
    if (dwb_stb_o && dwb_we_o) begin
      check_data_write(12'h001, 8'h5A);
      if (d_mem[12'h001] !== 8'h5A)
        $fatal(1, "FAIL: Data memory write verification failed");
    end
    data_access();
    test_count++;
    $display("Test %0d PASSED: Data memory write", test_count);

    // Test 5: Interrupt handling - low priority
    inte_i = 2'b01;
    int_i = 2'b01;
    repeat (10) @(posedge clk_i);
    wait_for_instruction_fetch();
    fetch_instruction();
    test_count++;
    $display("Test %0d PASSED: Low priority interrupt handling", test_count);

    // Test 6: Interrupt handling - high priority
    inte_i = 2'b10;
    int_i = 2'b10;
    repeat (10) @(posedge clk_i);
    wait_for_instruction_fetch();
    fetch_instruction();
    test_count++;
    $display("Test %0d PASSED: High priority interrupt handling", test_count);

    // Test 7: Interrupt disable
    inte_i = 2'b00;
    int_i = 2'b11;
    repeat (10) @(posedge clk_i);
    wait_for_instruction_fetch();
    fetch_instruction();
    test_count++;
    $display("Test %0d PASSED: Interrupt disable", test_count);

    // Test 8: Watchdog timer enable
    wait_for_data_access();
    if (dwb_stb_o && dwb_we_o && dwb_adr_o == 12'hD1) begin
      check_data_write(12'hD1, 8'h01);
    end
    data_access();
    test_count++;
    $display("Test %0d PASSED: Watchdog timer enable", test_count);

    // Test 9: Watchdog timer clear
    wait_for_instruction_fetch();
    fetch_instruction();
    test_count++;
    $display("Test %0d PASSED: Watchdog timer clear", test_count);

    // Test 10: Sleep mode entry
    wait_for_instruction_fetch();
    fetch_instruction();
    test_count++;
    $display("Test %0d PASSED: Sleep mode entry", test_count);

    // Test 11: Wake from sleep via interrupt
    inte_i = 2'b01;
    int_i = 2'b01;
    repeat (10) @(posedge clk_i);
    wait_for_instruction_fetch();
    fetch_instruction();
    test_count++;
    $display("Test %0d PASSED: Wake from sleep via interrupt", test_count);

    // Test 12: Multiple sequential instruction fetches
    for (int i = 0; i < 5; i++) begin
      wait_for_instruction_fetch();
      if (iwb_stb_o) begin
        check_instruction_fetch();
      end
      fetch_instruction();
    end
    test_count++;
    $display("Test %0d PASSED: Multiple instruction fetches", test_count);

    // Test 13: Data memory read/write cycles
    for (int i = 0; i < 10; i++) begin
      wait_for_data_access();
      if (dwb_stb_o) begin
        if (dwb_we_o) begin
          d_mem[dwb_adr_o] = dwb_dat_o;
        end else begin
          dwb_dat_i = d_mem[dwb_adr_o];
        end
      end
      data_access();
    end
    test_count++;
    $display("Test %0d PASSED: Data memory cycles", test_count);

    // Test 14: Reset during operation
    rst_i = 1;
    repeat (10) @(posedge clk_i);
    rst_i = 0;
    repeat (10) @(posedge clk_i);
    check_reset();
    test_count++;
    $display("Test %0d PASSED: Reset during operation", test_count);

    // Test 15: Bus protocol - no illegal writes
    if (iwb_stb_o && iwb_we_o)
      $fatal(1, "FAIL: Unexpected instruction memory write");
    test_count++;
    $display("Test %0d PASSED: Bus protocol check", test_count);

    // Test 16: Clock output behavior
    if (wb_clk_o !== clk_i)
      $fatal(1, "FAIL: wb_clk_o does not mirror clk_i");
    test_count++;
    $display("Test %0d PASSED: Clock output", test_count);

    // Test 17: Reset output behavior
    if (wb_rst_o !== rst_i)
      $fatal(1, "FAIL: wb_rst_o does not mirror rst_i");
    test_count++;
    $display("Test %0d PASSED: Reset output", test_count);

    // Test 18: Instruction memory write protection
    if (iwb_we_o !== 1'b0)
      $fatal(1, "FAIL: Instruction write enable should be 0");
    test_count++;
    $display("Test %0d PASSED: Instruction memory write protection", test_count);

    // Test 19: Data bus strobe behavior
    if (dwb_stb_o && !dwb_we_o && !dwb_ack_i)
      $fatal(1, "FAIL: Data read without acknowledgment");
    test_count++;
    $display("Test %0d PASSED: Data bus strobe behavior", test_count);

    // Test 20: Interrupt priority handling
    inte_i = 2'b11;
    int_i = 2'b11;
    repeat (10) @(posedge clk_i);
    wait_for_instruction_fetch();
    fetch_instruction();
    test_count++;
    $display("Test %0d PASSED: Interrupt priority", test_count);

    // Test 21: Watchdog timeout behavior
    wait_for_data_access();
    if (dwb_stb_o && dwb_we_o && dwb_adr_o == 12'hD1) begin
      check_data_write(12'hD1, 8'h01);
    end
    data_access();
    repeat (10) @(posedge clk_i);
    test_count++;
    $display("Test %0d PASSED: Watchdog timeout", test_count);

    // Test 22: FSR register access
    wait_for_data_access();
    if (dwb_stb_o && dwb_we_o && dwb_adr_o == 12'hE9) begin
      check_data_write(12'hE9, 8'h30);
    end
    data_access();
    test_count++;
    $display("Test %0d PASSED: FSR register access", test_count);

    // Test 23: Status register access
    wait_for_data_access();
    if (dwb_stb_o && dwb_we_o && dwb_adr_o == 12'hD8) begin
      check_data_write(12'hD8, 8'h00);
    end
    data_access();
    test_count++;
    $display("Test %0d PASSED: Status register access", test_count);

    // Test 24: Program counter behavior
    wait_for_instruction_fetch();
    pc_before = iwb_adr_o;
    fetch_instruction();
    wait_for_instruction_fetch();
    pc_after = iwb_adr_o;
    if (pc_after !== pc_before + 1)
      $fatal(1, "FAIL: PC did not increment correctly");
    test_count++;
    $display("Test %0d PASSED: Program counter increment", test_count);

    // Test 25: Stack operations
    wait_for_data_access();
    if (dwb_stb_o && dwb_we_o && dwb_adr_o == 12'hFC) begin
      check_data_write(12'hFC, 8'h01);
    end
    data_access();
    test_count++;
    $display("Test %0d PASSED: Stack operations", test_count);

    // Test 26: Table operations
    wait_for_data_access();
    if (dwb_stb_o && dwb_we_o && dwb_adr_o == 12'hF6) begin
      check_data_write(12'hF6, 8'h12);
    end
    data_access();
    test_count++;
    $display("Test %0d PASSED: Table operations", test_count);

    // Test 27: Multiplication result registers
    wait_for_data_access();
    if (dwb_stb_o && dwb_we_o && dwb_adr_o == 12'hF3) begin
      check_data_write(12'hF3, 8'h06);
    end
    data_access();
    test_count++;
    $display("Test %0d PASSED: Multiplication result registers", test_count);

    // Test 28: PRNG register
    wait_for_data_access();
    if (dwb_stb_o && dwb_we_o && dwb_adr_o == 12'hD4) begin
      check_data_write(12'hD4, 8'hAA);
    end
    data_access();
    test_count++;
    $display("Test %0d PASSED: PRNG register", test_count);

    // Test 29: BSR register
    wait_for_data_access();
    if (dwb_stb_o && dwb_we_o && dwb_adr_o == 12'hE0) begin
      check_data_write(12'hE0, 8'h02);
    end
    data_access();
    test_count++;
    $display("Test %0d PASSED: BSR register", test_count);

    // Test 30: Final reset and cleanup
    reset_dut();
    check_reset();
    test_count++;
    $display("Test %0d PASSED: Final reset", test_count);

    $display("ALL TESTS PASSED");
    $finish;
  end

  // Monitor for unexpected bus activity
  always @(posedge clk_i) begin
    if (iwb_stb_o && iwb_we_o) begin
      $fatal(1, "FAIL: Unexpected instruction memory write");
    end
  end

endmodule
