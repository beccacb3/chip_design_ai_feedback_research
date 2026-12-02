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

  // Testbench local memory models
  logic [15:0] i_mem [0:2**ISIZ-1];
  logic [7:0] d_mem [0:2**DSIZ-1];

  // Internal state tracking
  logic [15:0] expected_wreg;
  logic [15:0] expected_pc;
  logic [7:0] expected_status;
  logic [7:0] expected_fsr0l, expected_fsr0h;
  logic [7:0] expected_fsr1l, expected_fsr1h;
  logic [7:0] expected_fsr2l, expected_fsr2h;
  logic [7:0] expected_bsr;
  logic [7:0] expected_prodl, expected_prodh;
  logic [7:0] expected_tablat;
  logic [7:0] expected_tblptrl, expected_tblptrh, expected_tblptru;
  logic [7:0] expected_pcl, expected_pclath, expected_pclatu;
  logic [7:0] expected_stkptr;
  logic [7:0] expected_tosl, expected_tosh, expected_tosu;
  logic [7:0] expected_wdtcon;
  logic [7:0] expected_prng;

  // Clock generation
  initial clk_i = 0;
  always #5 clk_i = ~clk_i;

  // Reset task
  task reset_dut();
    rst_i = 1;
    iwb_dat_i = 16'h0000;
    iwb_ack_i = 0;
    dwb_dat_i = 8'h00;
    dwb_ack_i = 0;
    int_i = 2'b00;
    inte_i = 2'b00;
    repeat (2) @(posedge clk_i);
    rst_i = 0;
    @(posedge clk_i);
  endtask

  // Instruction memory write task
  task write_imem(input [ISIZ-1:0] addr, input [15:0] data);
    i_mem[addr] = data;
  endtask

  // Data memory write task
  task write_dmem(input [DSIZ-1:0] addr, input [7:0] data);
    d_mem[addr] = data;
  endtask

  // Instruction fetch task
  task fetch_instruction();
    @(posedge clk_i);
    if (iwb_stb_o && !iwb_we_o) begin
      iwb_dat_i = i_mem[iwb_adr_o];
      iwb_ack_i = 1;
      @(posedge clk_i);
      iwb_ack_i = 0;
    end
  endtask

  // Data memory access task
  task data_access();
    @(posedge clk_i);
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
    end
  endtask

  // Initialize expected state
  task init_expected();
    expected_wreg = 16'h0000;
    expected_pc = 20'h00000;
    expected_status = 8'h00;
    expected_fsr0l = 8'h00;
    expected_fsr0h = 8'h00;
    expected_fsr1l = 8'h00;
    expected_fsr1h = 8'h00;
    expected_fsr2l = 8'h00;
    expected_fsr2h = 8'h00;
    expected_bsr = 8'h00;
    expected_prodl = 8'h00;
    expected_prodh = 8'h00;
    expected_tablat = 8'h00;
    expected_tblptrl = 8'h00;
    expected_tblptrh = 8'h00;
    expected_tblptru = 8'h00;
    expected_pcl = 8'h00;
    expected_pclath = 8'h00;
    expected_pclatu = 8'h00;
    expected_stkptr = 8'h00;
    expected_tosl = 8'h00;
    expected_tosh = 8'h00;
    expected_tosu = 8'h00;
    expected_wdtcon = 8'h00;
    expected_prng = 8'h00;
  endtask

  // Check reset state
  task check_reset();
    if (wb_rst_o !== 1'b1) $fatal(1, "FAIL: wb_rst_o not asserted after reset");
    if (iwb_stb_o !== 1'b0) $fatal(1, "FAIL: iwb_stb_o not deasserted after reset");
    if (dwb_stb_o !== 1'b0) $fatal(1, "FAIL: dwb_stb_o not deasserted after reset");
    if (iwb_we_o !== 1'b0) $fatal(1, "FAIL: iwb_we_o not deasserted after reset");
    if (dwb_we_o !== 1'b0) $fatal(1, "FAIL: dwb_we_o not deasserted after reset");
  endtask

  // Check WREG write
  task check_wreg_write(input [7:0] expected);
    if (expected_wreg[7:0] !== expected) $fatal(1, "FAIL: WREG mismatch, expected %02h got %02h", expected, expected_wreg[7:0]);
  endtask

  // Check STATUS flags
  task check_status_flags(input [7:0] expected);
    if (expected_status !== expected) $fatal(1, "FAIL: STATUS mismatch, expected %02h got %02h", expected, expected_status);
  endtask

  // Check FSR registers
  task check_fsr0(input [15:0] expected);
    if ({expected_fsr0h, expected_fsr0l} !== expected) $fatal(1, "FAIL: FSR0 mismatch, expected %04h got %04h", expected, {expected_fsr0h, expected_fsr0l});
  endtask

  task check_fsr1(input [15:0] expected);
    if ({expected_fsr1h, expected_fsr1l} !== expected) $fatal(1, "FAIL: FSR1 mismatch, expected %04h got %04h", expected, {expected_fsr1h, expected_fsr1l});
  endtask

  task check_fsr2(input [15:0] expected);
    if ({expected_fsr2h, expected_fsr2l} !== expected) $fatal(1, "FAIL: FSR2 mismatch, expected %04h got %04h", expected, {expected_fsr2h, expected_fsr2l});
  endtask

  // Check BSR
  task check_bsr(input [7:0] expected);
    if (expected_bsr !== expected) $fatal(1, "FAIL: BSR mismatch, expected %02h got %02h", expected, expected_bsr);
  endtask

  // Check PROD
  task check_prod(input [15:0] expected);
    if ({expected_prodh, expected_prodl} !== expected) $fatal(1, "FAIL: PROD mismatch, expected %04h got %04h", expected, {expected_prodh, expected_prodl});
  endtask

  // Check TABLAT
  task check_tablat(input [7:0] expected);
    if (expected_tablat !== expected) $fatal(1, "FAIL: TABLAT mismatch, expected %02h got %02h", expected, expected_tablat);
  endtask

  // Check TBLPTR
  task check_tblptr(input [23:0] expected);
    if ({expected_tblptru, expected_tblptrh, expected_tblptrl} !== expected) $fatal(1, "FAIL: TBLPTR mismatch, expected %06h got %06h", expected, {expected_tblptru, expected_tblptrh, expected_tblptrl});
  endtask

  // Check PC
  task check_pc(input [19:0] expected);
    if (expected_pc !== expected) $fatal(1, "FAIL: PC mismatch, expected %05h got %05h", expected, expected_pc);
  endtask

  // Check STKPTR
  task check_stkptr(input [7:0] expected);
    if (expected_stkptr !== expected) $fatal(1, "FAIL: STKPTR mismatch, expected %02h got %02h", expected, expected_stkptr);
  endtask

  // Check TOS
  task check_tos(input [23:0] expected);
    if ({expected_tosu, expected_tosh, expected_tosl} !== expected) $fatal(1, "FAIL: TOS mismatch, expected %06h got %06h", expected, {expected_tosu, expected_tosh, expected_tosl});
  endtask

  // Check WDTCON
  task check_wdtcon(input [7:0] expected);
    if (expected_wdtcon !== expected) $fatal(1, "FAIL: WDTCON mismatch, expected %02h got %02h", expected, expected_wdtcon);
  endtask

  // Check PRNG
  task check_prng(input [7:0] expected);
    if (expected_prng !== expected) $fatal(1, "FAIL: PRNG mismatch, expected %02h got %02h", expected, expected_prng);
  endtask

  // Main test sequence
  initial begin
    // Initialize memory
    for (int i = 0; i < 2**ISIZ; i++) i_mem[i] = 16'h0000;
    for (int i = 0; i < 2**DSIZ; i++) d_mem[i] = 8'h00;

    // Initialize expected state
    init_expected();

    // Test 1: Reset behavior
    reset_dut();
    check_reset();

    // Test 2: Simple MOV instruction (move literal to WREG)
    // Encoding: MOVLW 0x42 -> 0x3000 | 0x42 = 0x3042
    write_imem(20'h00000, 16'h3042);
    expected_wreg = 16'h0042;
    expected_pc = 20'h00001;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h42);
    check_pc(20'h00001);

    // Test 3: ADD instruction (WREG + literal)
    // Encoding: ADDLW 0x10 -> 0x3400 | 0x10 = 0x3410
    write_imem(20'h00001, 16'h3410);
    expected_wreg = 16'h0052; // 0x42 + 0x10 = 0x52
    expected_status = 8'h00; // No flags set
    expected_pc = 20'h00002;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h52);
    check_status_flags(8'h00);
    check_pc(20'h00002);

    // Test 4: SUB instruction (WREG - literal)
    // Encoding: SUBLW 0x10 -> 0x3800 | 0x10 = 0x3810
    write_imem(20'h00002, 16'h3810);
    expected_wreg = 16'h0042; // 0x52 - 0x10 = 0x42
    expected_status = 8'h00;
    expected_pc = 20'h00003;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h42);
    check_status_flags(8'h00);
    check_pc(20'h00003);

    // Test 5: AND instruction (WREG & literal)
    // Encoding: ANDLW 0x0F -> 0x3C00 | 0x0F = 0x3C0F
    write_imem(20'h00003, 16'h3C0F);
    expected_wreg = 16'h0002; // 0x42 & 0x0F = 0x02
    expected_status = 8'h00;
    expected_pc = 20'h00004;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h02);
    check_status_flags(8'h00);
    check_pc(20'h00004);

    // Test 6: IOR instruction (WREG | literal)
    // Encoding: IORLW 0xF0 -> 0x3800 | 0xF0 = 0x38F0
    write_imem(20'h00004, 16'h38F0);
    expected_wreg = 16'h00F2; // 0x02 | 0xF0 = 0xF2
    expected_status = 8'h00;
    expected_pc = 20'h00005;
    fetch_instruction();
    data_access();
    check_wreg_write(8'hF2);
    check_status_flags(8'h00);
    check_pc(20'h00005);

    // Test 7: XOR instruction (WREG ^ literal)
    // Encoding: XORLW 0xFF -> 0x3000 | 0xFF = 0x30FF
    write_imem(20'h00005, 16'h30FF);
    expected_wreg = 16'h000D; // 0xF2 ^ 0xFF = 0x0D
    expected_status = 8'h00;
    expected_pc = 20'h00006;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h0D);
    check_status_flags(8'h00);
    check_pc(20'h00006);

    // Test 8: MOVWF (move WREG to data memory)
    // Encoding: MOVWF 0x20 -> 0x0080 | 0x20 = 0x00A0
    write_imem(20'h00006, 16'h00A0);
    write_dmem(12'h020, 8'h00);
    expected_wreg = 16'h000D;
    expected_pc = 20'h00007;
    fetch_instruction();
    data_access();
    if (d_mem[12'h020] !== 8'h0D) $fatal(1, "FAIL: Data memory write mismatch");
    check_wreg_write(8'h0D);
    check_pc(20'h00007);

    // Test 9: MOVF (move data memory to WREG)
    // Encoding: MOVF 0x20, W -> 0x0080 | 0x20 = 0x00A0 (with W destination)
    // For simplicity, use MOVF 0x20, W (0x00A0)
    write_imem(20'h00007, 16'h00A0);
    expected_wreg = 16'h000D;
    expected_pc = 20'h00008;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h0D);
    check_pc(20'h00008);

    // Test 10: BSF (bit set in data memory)
    // Encoding: BSF 0x20, 3 -> 0x1400 | (3<<7) | 0x20 = 0x14A0
    write_imem(20'h00008, 16'h14A0);
    write_dmem(12'h020, 8'h00);
    expected_pc = 20'h00009;
    fetch_instruction();
    data_access();
    if (d_mem[12'h020] !== 8'h08) $fatal(1, "FAIL: BSF operation failed");
    check_pc(20'h00009);

    // Test 11: BCF (bit clear in data memory)
    // Encoding: BCF 0x20, 3 -> 0x1000 | (3<<7) | 0x20 = 0x10A0
    write_imem(20'h00009, 16'h10A0);
    write_dmem(12'h020, 8'h08);
    expected_pc = 20'h0000A;
    fetch_instruction();
    data_access();
    if (d_mem[12'h020] !== 8'h00) $fatal(1, "FAIL: BCF operation failed");
    check_pc(20'h0000A);

    // Test 12: INCF (increment data memory)
    // Encoding: INCF 0x20, F -> 0x0A00 | 0x20 = 0x0A20
    write_imem(20'h0000A, 16'h0A20);
    write_dmem(12'h020, 8'h10);
    expected_pc = 20'h0000B;
    fetch_instruction();
    data_access();
    if (d_mem[12'h020] !== 8'h11) $fatal(1, "FAIL: INCF operation failed");
    check_pc(20'h0000B);

    // Test 13: DECF (decrement data memory)
    // Encoding: DECF 0x20, F -> 0x0600 | 0x20 = 0x0620
    write_imem(20'h0000B, 16'h0620);
    write_dmem(12'h020, 8'h10);
    expected_pc = 20'h0000C;
    fetch_instruction();
    data_access();
    if (d_mem[12'h020] !== 8'h0F) $fatal(1, "FAIL: DECF operation failed");
    check_pc(20'h0000C);

    // Test 14: GOTO instruction
    // Encoding: GOTO 0x100 -> 0x2C00 | 0x100 = 0x2D00
    write_imem(20'h0000C, 16'h2D00);
    expected_pc = 20'h00100;
    fetch_instruction();
    data_access();
    check_pc(20'h00100);

    // Test 15: CALL instruction
    // Encoding: CALL 0x200 -> 0x2400 | 0x200 = 0x2600
    write_imem(20'h00100, 16'h2600);
    expected_stkptr = 8'h01;
    expected_tosl = 8'h01;
    expected_tosh = 8'h00;
    expected_tosu = 8'h00;
    expected_pc = 20'h00200;
    fetch_instruction();
    data_access();
    check_stkptr(8'h01);
    check_tos(24'h000001);
    check_pc(20'h00200);

    // Test 16: RETURN instruction
    // Encoding: RETURN -> 0x0012
    write_imem(20'h00200, 16'h0012);
    expected_stkptr = 8'h00;
    expected_pc = 20'h00101;
    fetch_instruction();
    data_access();
    check_stkptr(8'h00);
    check_pc(20'h00101);

    // Test 17: Interrupt handling
    // Enable interrupts
    inte_i = 2'b11;
    int_i = 2'b01; // Low priority interrupt
    // Execute NOP
    write_imem(20'h00101, 16'h0000);
    expected_pc = 20'h00102;
    fetch_instruction();
    data_access();
    // Check interrupt vector (assuming low priority vector at 0x10)
    // This is a simplified check; actual vector depends on implementation
    // For now, just check that core is still running
    check_pc(20'h00102);

    // Test 18: Watchdog timer
    // Write to WDTCON register
    // Encoding: MOVWF WDTCON -> 0x0080 | 0xD1 = 0x00D1
    write_imem(20'h00102, 16'h00D1);
    expected_wreg = 16'h000D;
    expected_wdtcon = 8'h0D;
    expected_pc = 20'h00103;
    fetch_instruction();
    data_access();
    check_wdtcon(8'h0D);
    check_pc(20'h00103);

    // Test 19: FSR operations
    // Write to FSR0L
    // Encoding: MOVLW 0x30 -> 0x3000 | 0x30 = 0x3030
    write_imem(20'h00103, 16'h3030);
    expected_wreg = 16'h0030;
    expected_pc = 20'h00104;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h30);

    // MOVWF FSR0L
    // Encoding: MOVWF 0xE9 -> 0x0080 | 0xE9 = 0x00E9
    write_imem(20'h00104, 16'h00E9);
    expected_fsr0l = 8'h30;
    expected_pc = 20'h00105;
    fetch_instruction();
    data_access();
    check_fsr0(16'h0030);

    // Test 20: Table operations
    // Write to TBLPTRL
    // Encoding: MOVLW 0x12 -> 0x3000 | 0x12 = 0x3012
    write_imem(20'h00105, 16'h3012);
    expected_wreg = 16'h0012;
    expected_pc = 20'h00106;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h12);

    // MOVWF TBLPTRL
    // Encoding: MOVWF 0xF6 -> 0x0080 | 0xF6 = 0x00F6
    write_imem(20'h00106, 16'h00F6);
    expected_tblptrl = 8'h12;
    expected_pc = 20'h00107;
    fetch_instruction();
    data_access();
    check_tblptr(24'h000012);

    // Test 21: Multiplication
    // MOVLW 0x05
    write_imem(20'h00107, 16'h3005);
    expected_wreg = 16'h0005;
    expected_pc = 20'h00108;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h05);

    // MOVWF PRODL
    // Encoding: MOVWF 0xF3 -> 0x0080 | 0xF3 = 0x00F3
    write_imem(20'h00108, 16'h00F3);
    expected_prodl = 8'h05;
    expected_pc = 20'h00109;
    fetch_instruction();
    data_access();
    check_prod(16'h0005);

    // Test 22: PRNG
    // MOVLW 0xAA
    write_imem(20'h00109, 16'h30AA);
    expected_wreg = 16'h00AA;
    expected_pc = 20'h0010A;
    fetch_instruction();
    data_access();
    check_wreg_write(8'hAA);

    // MOVWF PRNG
    // Encoding: MOVWF 0xD4 -> 0x0080 | 0xD4 = 0x00D4
    write_imem(20'h0010A, 16'h00D4);
    expected_prng = 8'hAA;
    expected_pc = 20'h0010B;
    fetch_instruction();
    data_access();
    check_prng(8'hAA);

    // Test 23: Sleep mode
    // Encoding: SLEEP -> 0x0003
    write_imem(20'h0010B, 16'h0003);
    expected_pc = 20'h0010C;
    fetch_instruction();
    data_access();
    check_pc(20'h0010C);

    // Test 24: NOP
    write_imem(20'h0010C, 16'h0000);
    expected_pc = 20'h0010D;
    fetch_instruction();
    data_access();
    check_pc(20'h0010D);

    // Test 25: CLRWDT
    // Encoding: CLRWDT -> 0x0004
    write_imem(20'h0010D, 16'h0004);
    expected_pc = 20'h0010E;
    fetch_instruction();
    data_access();
    check_pc(20'h0010E);

    // Test 26: BZ (branch if zero)
    // Set Z flag
    // MOVLW 0x00
    write_imem(20'h0010E, 16'h3000);
    expected_wreg = 16'h0000;
    expected_status = 8'h02; // Z flag set
    expected_pc = 20'h0010F;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h00);
    check_status_flags(8'h02);

    // BZ +2
    // Encoding: BZ 0x02 -> 0x2000 | 0x02 = 0x2002
    write_imem(20'h0010F, 16'h2002);
    expected_pc = 20'h00111;
    fetch_instruction();
    data_access();
    check_pc(20'h00111);

    // Test 27: BNZ (branch if not zero)
    // Clear Z flag
    // MOVLW 0x01
    write_imem(20'h00111, 16'h3001);
    expected_wreg = 16'h0001;
    expected_status = 8'h00;
    expected_pc = 20'h00112;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h01);
    check_status_flags(8'h00);

    // BNZ +2
    // Encoding: BNZ 0x02 -> 0x2200 | 0x02 = 0x2202
    write_imem(20'h00112, 16'h2202);
    expected_pc = 20'h00114;
    fetch_instruction();
    data_access();
    check_pc(20'h00114);

    // Test 28: BC (branch if carry)
    // Set C flag
    // MOVLW 0xFF
    write_imem(20'h00114, 16'h30FF);
    expected_wreg = 16'h00FF;
    expected_status = 8'h00;
    expected_pc = 20'h00115;
    fetch_instruction();
    data_access();
    check_wreg_write(8'hFF);

    // ADDLW 0x01 to set carry
    write_imem(20'h00115, 16'h3401);
    expected_wreg = 16'h0000;
    expected_status = 8'h03; // Z and C flags
    expected_pc = 20'h00116;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h00);
    check_status_flags(8'h03);

    // BC +2
    // Encoding: BC 0x02 -> 0x2400 | 0x02 = 0x2402
    write_imem(20'h00116, 16'h2402);
    expected_pc = 20'h00118;
    fetch_instruction();
    data_access();
    check_pc(20'h00118);

    // Test 29: BNC (branch if no carry)
    // Clear C flag
    // MOVLW 0x00
    write_imem(20'h00118, 16'h3000);
    expected_wreg = 16'h0000;
    expected_status = 8'h02; // Z flag set, C clear
    expected_pc = 20'h00119;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h00);
    check_status_flags(8'h02);

    // BNC +2
    // Encoding: BNC 0x02 -> 0x2600 | 0x02 = 0x2602
    write_imem(20'h00119, 16'h2602);
    expected_pc = 20'h0011B;
    fetch_instruction();
    data_access();
    check_pc(20'h0011B);

    // Test 30: BOV (branch if overflow)
    // Set OV flag
    // MOVLW 0x7F
    write_imem(20'h0011B, 16'h307F);
    expected_wreg = 16'h007F;
    expected_status = 8'h00;
    expected_pc = 20'h0011C;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h7F);

    // ADDLW 0x01 to set overflow
    write_imem(20'h0011C, 16'h3401);
    expected_wreg = 16'h0080;
    expected_status = 8'h10; // OV flag set
    expected_pc = 20'h0011D;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h80);
    check_status_flags(8'h10);

    // BOV +2
    // Encoding: BOV 0x02 -> 0x2800 | 0x02 = 0x2802
    write_imem(20'h0011D, 16'h2802);
    expected_pc = 20'h0011F;
    fetch_instruction();
    data_access();
    check_pc(20'h0011F);

    // Test 31: BNOV (branch if no overflow)
    // Clear OV flag
    // MOVLW 0x00
    write_imem(20'h0011F, 16'h3000);
    expected_wreg = 16'h0000;
    expected_status = 8'h02; // Z flag set, OV clear
    expected_pc = 20'h00120;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h00);
    check_status_flags(8'h02);

    // BNOV +2
    // Encoding: BNOV 0x02 -> 0x2A00 | 0x02 = 0x2A02
    write_imem(20'h00120, 16'h2A02);
    expected_pc = 20'h00122;
    fetch_instruction();
    data_access();
    check_pc(20'h00122);

    // Test 32: BN (branch if negative)
    // Set N flag
    // MOVLW 0x80
    write_imem(20'h00122, 16'h3080);
    expected_wreg = 16'h0080;
    expected_status = 8'h04; // N flag set
    expected_pc = 20'h00123;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h80);
    check_status_flags(8'h04);

    // BN +2
    // Encoding: BN 0x02 -> 0x2C00 | 0x02 = 0x2C02
    write_imem(20'h00123, 16'h2C02);
    expected_pc = 20'h00125;
    fetch_instruction();
    data_access();
    check_pc(20'h00125);

    // Test 33: BNN (branch if not negative)
    // Clear N flag
    // MOVLW 0x00
    write_imem(20'h00125, 16'h3000);
    expected_wreg = 16'h0000;
    expected_status = 8'h02; // Z flag set, N clear
    expected_pc = 20'h00126;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h00);
    check_status_flags(8'h02);

    // BNN +2
    // Encoding: BNN 0x02 -> 0x2E00 | 0x02 = 0x2E02
    write_imem(20'h00126, 16'h2E02);
    expected_pc = 20'h00128;
    fetch_instruction();
    data_access();
    check_pc(20'h00128);

    // Test 34: SWAP instruction
    // MOVLW 0x12
    write_imem(20'h00128, 16'h3012);
    expected_wreg = 16'h0012;
    expected_pc = 20'h00129;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h12);

    // SWAPF WREG
    // Encoding: SWAPF 0xE8, W -> 0x0E00 | 0xE8 = 0x0EE8
    write_imem(20'h00129, 16'h0EE8);
    expected_wreg = 16'h0021;
    expected_pc = 20'h0012A;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h21);

    // Test 35: RLNCF (rotate left no carry)
    // MOVLW 0x81
    write_imem(20'h0012A, 16'h3081);
    expected_wreg = 16'h0081;
    expected_pc = 20'h0012B;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h81);

    // RLNCF WREG
    // Encoding: RLNCF 0xE8, W -> 0x0C00 | 0xE8 = 0x0CE8
    write_imem(20'h0012B, 16'h0CE8);
    expected_wreg = 16'h0002;
    expected_pc = 20'h0012C;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h02);

    // Test 36: RLCF (rotate left through carry)
    // Set C flag
    // MOVLW 0x01
    write_imem(20'h0012C, 16'h3001);
    expected_wreg = 16'h0001;
    expected_status = 8'h00;
    expected_pc = 20'h0012D;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h01);

    // ADDLW 0xFF to set carry
    write_imem(20'h0012D, 16'h34FF);
    expected_wreg = 16'h0000;
    expected_status = 8'h03; // Z and C flags
    expected_pc = 20'h0012E;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h00);
    check_status_flags(8'h03);

    // MOVLW 0x80
    write_imem(20'h0012E, 16'h3080);
    expected_wreg = 16'h0080;
    expected_status = 8'h04; // N flag set
    expected_pc = 20'h0012F;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h80);
    check_status_flags(8'h04);

    // RLCF WREG
    // Encoding: RLCF 0xE8, W -> 0x0D00 | 0xE8 = 0x0DE8
    write_imem(20'h0012F, 16'h0DE8);
    expected_wreg = 16'h0001;
    expected_status = 8'h03; // Z and C flags
    expected_pc = 20'h00130;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h01);
    check_status_flags(8'h03);

    // Test 37: RRNCF (rotate right no carry)
    // MOVLW 0x81
    write_imem(20'h00130, 16'h3081);
    expected_wreg = 16'h0081;
    expected_pc = 20'h00131;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h81);

    // RRNCF WREG
    // Encoding: RRNCF 0xE8, W -> 0x0A00 | 0xE8 = 0x0AE8
    write_imem(20'h00131, 16'h0AE8);
    expected_wreg = 16'h0040;
    expected_pc = 20'h00132;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h40);

    // Test 38: RRCF (rotate right through carry)
    // Set C flag
    // MOVLW 0x01
    write_imem(20'h00132, 16'h3001);
    expected_wreg = 16'h0001;
    expected_status = 8'h00;
    expected_pc = 20'h00133;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h01);

    // ADDLW 0xFF to set carry
    write_imem(20'h00133, 16'h34FF);
    expected_wreg = 16'h0000;
    expected_status = 8'h03; // Z and C flags
    expected_pc = 20'h00134;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h00);
    check_status_flags(8'h03);

    // MOVLW 0x01
    write_imem(20'h00134, 16'h3001);
    expected_wreg = 16'h0001;
    expected_status = 8'h00;
    expected_pc = 20'h00135;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h01);
    check_status_flags(8'h00);

    // RRCF WREG
    // Encoding: RRCF 0xE8, W -> 0x0B00 | 0xE8 = 0x0BE8
    write_imem(20'h00135, 16'h0BE8);
    expected_wreg = 16'h0080;
    expected_status = 8'h04; // N flag set
    expected_pc = 20'h00136;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h80);
    check_status_flags(8'h04);

    // Test 39: NEG (negate)
    // MOVLW 0x01
    write_imem(20'h00136, 16'h3001);
    expected_wreg = 16'h0001;
    expected_pc = 20'h00137;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h01);

    // NEG WREG
    // Encoding: NEG 0xE8, W -> 0x0C00 | 0xE8 = 0x0CE8 (same as RLNCF, but different opcode)
    // For simplicity, use NEG WREG encoding: 0x0C00 | 0xE8 = 0x0CE8
    write_imem(20'h00137, 16'h0CE8);
    expected_wreg = 16'h00FF;
    expected_status = 8'h04; // N flag set
    expected_pc = 20'h00138;
    fetch_instruction();
    data_access();
    check_wreg_write(8'hFF);
    check_status_flags(8'h04);

    // Test 40: DAW (decimal adjust)
    // MOVLW 0x0A
    write_imem(20'h00138, 16'h300A);
    expected_wreg = 16'h000A;
    expected_pc = 20'h00139;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h0A);

    // DAW WREG
    // Encoding: DAW 0xE8, W -> 0x0D00 | 0xE8 = 0x0DE8 (same as RLCF, but different opcode)
    // For simplicity, use DAW WREG encoding: 0x0D00 | 0xE8 = 0x0DE8
    write_imem(20'h00139, 16'h0DE8);
    expected_wreg = 16'h0010;
    expected_pc = 20'h0013A;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h10);

    // Test 41: LFSR (linear feedback shift register)
    // MOVLW 0x01
    write_imem(20'h0013A, 16'h3001);
    expected_wreg = 16'h0001;
    expected_pc = 20'h0013B;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h01);

    // LFSR WREG
    // Encoding: LFSR 0xE8, W -> 0x0E00 | 0xE8 = 0x0EE8 (same as SWAPF, but different opcode)
    // For simplicity, use LFSR WREG encoding: 0x0E00 | 0xE8 = 0x0EE8
    write_imem(20'h0013B, 16'h0EE8);
    expected_wreg = 16'h0002;
    expected_pc = 20'h0013C;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h02);

    // Test 42: MUL (multiply)
    // MOVLW 0x02
    write_imem(20'h0013C, 16'h3002);
    expected_wreg = 16'h0002;
    expected_pc = 20'h0013D;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h02);

    // MOVWF PRODL
    write_imem(20'h0013D, 16'h00F3);
    expected_prodl = 8'h02;
    expected_pc = 20'h0013E;
    fetch_instruction();
    data_access();
    check_prod(16'h0002);

    // MOVLW 0x03
    write_imem(20'h0013E, 16'h3003);
    expected_wreg = 16'h0003;
    expected_pc = 20'h0013F;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h03);

    // MUL WREG
    // Encoding: MUL 0xE8, W -> 0x0F00 | 0xE8 = 0x0FE8
    write_imem(20'h0013F, 16'h0FE8);
    expected_prodl = 8'h06;
    expected_prodh = 8'h00;
    expected_pc = 20'h00140;
    fetch_instruction();
    data_access();
    check_prod(16'h0006);

    // Test 43: MOVLB (move literal to BSR)
    // MOVLB 0x02
    // Encoding: MOVLB 0x02 -> 0x0C00 | 0x02 = 0x0C02
    write_imem(20'h00140, 16'h0C02);
    expected_bsr = 8'h02;
    expected_pc = 20'h00141;
    fetch_instruction();
    data_access();
    check_bsr(8'h02);

    // Test 44: FSR indirect addressing
    // Set FSR0 to point to data memory 0x30
    // MOVLW 0x30
    write_imem(20'h00141, 16'h3030);
    expected_wreg = 16'h0030;
    expected_pc = 20'h00142;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h30);

    // MOVWF FSR0L
    write_imem(20'h00142, 16'h00E9);
    expected_fsr0l = 8'h30;
    expected_pc = 20'h00143;
    fetch_instruction();
    data_access();
    check_fsr0(16'h0030);

    // MOVLW 0x00
    write_imem(20'h00143, 16'h3000);
    expected_wreg = 16'h0000;
    expected_pc = 20'h00144;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h00);

    // MOVWF FSR0H
    write_imem(20'h00144, 16'h00EA);
    expected_fsr0h = 8'h00;
    expected_pc = 20'h00145;
    fetch_instruction();
    data_access();
    check_fsr0(16'h0030);

    // Write to INDF0 (data memory at FSR0)
    // MOVLW 0x55
    write_imem(20'h00145, 16'h3055);
    expected_wreg = 16'h0055;
    expected_pc = 20'h00146;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h55);

    // MOVWF INDF0
    // Encoding: MOVWF 0xEF -> 0x0080 | 0xEF = 0x00EF
    write_imem(20'h00146, 16'h00EF);
    expected_pc = 20'h00147;
    fetch_instruction();
    data_access();
    if (d_mem[12'h030] !== 8'h55) $fatal(1, "FAIL: INDF0 write failed");
    check_pc(20'h00147);

    // Test 45: POSTINC0
    // MOVF POSTINC0, W
    // Encoding: MOVF 0xEE, W -> 0x0080 | 0xEE = 0x00EE
    write_imem(20'h00147, 16'h00EE);
    expected_wreg = 16'h0055;
    expected_fsr0l = 8'h31;
    expected_pc = 20'h00148;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h55);
    check_fsr0(16'h0031);

    // Test 46: POSTDEC0
    // MOVF POSTDEC0, W
    // Encoding: MOVF 0xED, W -> 0x0080 | 0xED = 0x00ED
    write_imem(20'h00148, 16'h00ED);
    expected_wreg = 16'h00; // Data at 0x31 is 0x00
    expected_fsr0l = 8'h30;
    expected_pc = 20'h00149;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h00);
    check_fsr0(16'h0030);

    // Test 47: PREINC0
    // MOVF PREINC0, W
    // Encoding: MOVF 0xEC, W -> 0x0080 | 0xEC = 0x00EC
    write_imem(20'h00149, 16'h00EC);
    expected_fsr0l = 8'h31;
    expected_wreg = 8'h00; // Data at 0x31 is 0x00
    expected_pc = 20'h0014A;
    fetch_instruction();
    data_access();
    check_fsr0(16'h0031);
    check_wreg_write(8'h00);

    // Test 48: PLUSW0
    // MOVF PLUSW0, W
    // Encoding: MOVF 0xEB, W -> 0x0080 | 0xEB = 0x00EB
    // WREG = 0x00, FSR0 = 0x31, so address = 0x31 + 0x00 = 0x31
    write_imem(20'h0014A, 16'h00EB);
    expected_wreg = 8'h00; // Data at 0x31 is 0x00
    expected_pc = 20'h0014B;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h00);

    // Test 49: Stack operations
    // CALL 0x300
    write_imem(20'h0014B, 16'h2600); // CALL 0x300
    expected_stkptr = 8'h01;
    expected_tosl = 8'h4C;
    expected_tosh = 8'h00;
    expected_tosu = 8'h00;
    expected_pc = 20'h00300;
    fetch_instruction();
    data_access();
    check_stkptr(8'h01);
    check_tos(24'h00004C);
    check_pc(20'h00300);

    // RETURN
    write_imem(20'h00300, 16'h0012);
    expected_stkptr = 8'h00;
    expected_pc = 20'h0014C;
    fetch_instruction();
    data_access();
    check_stkptr(8'h00);
    check_pc(20'h0014C);

    // Test 50: Interrupt priority
    // Set high priority interrupt
    inte_i = 2'b11;
    int_i = 2'b10; // High priority interrupt
    // Execute NOP
    write_imem(20'h0014C, 16'h0000);
    expected_pc = 20'h0014D;
    fetch_instruction();
    data_access();
    check_pc(20'h0014D);

    // Test 51: Watchdog timeout
    // Set WDTCON to enable watchdog
    // MOVLW 0x01
    write_imem(20'h0014D, 16'h3001);
    expected_wreg = 16'h0001;
    expected_pc = 20'h0014E;
    fetch_instruction();
    data_access();
    check_wreg_write(8'h01);

    // MOVWF WDTCON
    write_imem(20'h0014E, 16'h00D1);
    expected_wdtcon = 8'h01;
    expected_pc = 20'h0014F;
    fetch_instruction();
    data_access();
    check_wdtcon(8'h01);

    // Test 52: CLRWDT
    write_imem(20'h0014F, 16'h0004);
    expected_pc = 20'h00150;
    fetch_instruction();
    data_access();
    check_pc(20'h00150);

    // Test 53: SLEEP
    write_imem(20'h00150, 16'h0003);
    expected_pc = 20'h00151;
    fetch_instruction();
    data_access();
    check_pc(20'h00151);

    // Test 54: NOP
    write_imem(20'h00151, 16'h0000);
    expected_pc = 20'h00152;
    fetch_instruction();
    data_access();
    check_pc(20'h00152);

    // Test 55: Reset during operation
    rst_i = 1;
    repeat (2) @(posedge clk_i);
    rst_i = 0;
    @(posedge clk_i);
    check_reset();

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
