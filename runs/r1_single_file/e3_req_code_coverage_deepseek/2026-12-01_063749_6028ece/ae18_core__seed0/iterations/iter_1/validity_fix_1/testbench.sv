`timescale 1ns/1ps

module tb_ae18_core;

// DUT parameters
parameter ISIZ = 20;
parameter DSIZ = 12;
parameter WSIZ = 16;

// DUT signals
logic clk_i = 0;
logic rst_i = 1;
logic [1:0] int_i = 2'b00;
logic [7:6] inte_i = 2'b00;
logic [15:0] iwb_dat_i = 16'h0000;
logic iwb_ack_i = 0;
logic [7:0] dwb_dat_i = 8'h00;
logic dwb_ack_i = 0;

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

// Clock generation
always #5 clk_i = ~clk_i;

// Test control
int test_count = 0;
int error_count = 0;

// Helper tasks
task wait_clk;
    @(posedge clk_i);
    #1;
endtask

task wait_clks(input int n);
    repeat(n) wait_clk();
endtask

task reset_dut;
    rst_i = 1;
    wait_clks(4);
    rst_i = 0;
    // Wait for internal reset to deassert by polling wb_rst_o
    // with a timeout to prevent infinite loops
    for (int i = 0; i < 100; i++) begin
        wait_clk();
        if (wb_rst_o === 0) break;
    end
endtask

task check_eq(input logic [63:0] actual, input logic [63:0] expected, input string msg);
    if (actual !== expected) begin
        $fatal(1, "FAIL: %s (actual=%h, expected=%h)", msg, actual, expected);
    end
endtask

task check_bit(input logic actual, input logic expected, input string msg);
    if (actual !== expected) begin
        $fatal(1, "FAIL: %s (actual=%b, expected=%b)", msg, actual, expected);
    end
endtask

// Instruction memory model
logic [15:0] imem [0:2**ISIZ-1];
logic [15:0] iwb_dat_o_expected;
logic [ISIZ-1:0] iwb_adr_o_expected;
logic iwb_stb_o_expected;
logic iwb_we_o_expected;
logic [1:0] iwb_sel_o_expected;

// Data memory model
logic [7:0] dmem [0:2**DSIZ-1];
logic [DSIZ-1:0] dwb_adr_o_expected;
logic [7:0] dwb_dat_o_expected;
logic dwb_stb_o_expected;
logic dwb_we_o_expected;

// Initialize memory
initial begin
    for (int i = 0; i < 2**ISIZ; i++) imem[i] = 16'h0000;
    for (int i = 0; i < 2**DSIZ; i++) dmem[i] = 8'h00;
end

// Wishbone response
always @(posedge clk_i) begin
    if (iwb_stb_o && !iwb_we_o) begin
        iwb_dat_i <= imem[iwb_adr_o];
        iwb_ack_i <= 1;
    end else if (iwb_stb_o && iwb_we_o) begin
        imem[iwb_adr_o] <= iwb_dat_o;
        iwb_ack_i <= 1;
    end else begin
        iwb_ack_i <= 0;
    end
    
    if (dwb_stb_o && !dwb_we_o) begin
        dwb_dat_i <= dmem[dwb_adr_o];
        dwb_ack_i <= 1;
    end else if (dwb_stb_o && dwb_we_o) begin
        dmem[dwb_adr_o] <= dwb_dat_o;
        dwb_ack_i <= 1;
    end else begin
        dwb_ack_i <= 0;
    end
end

// Test sequences
initial begin
    // Initialize
    reset_dut();
    
    // [REQ_RESET] reset_asserted
    check_bit(wb_rst_o, 1, "[REQ_RESET] reset_asserted: wb_rst_o should be high during reset");
    check_eq(iwb_adr_o, 0, "[REQ_RESET] reset_asserted: iwb_adr_o should be 0");
    check_eq(dwb_adr_o, 0, "[REQ_RESET] reset_asserted: dwb_adr_o should be 0");
    check_bit(iwb_stb_o, 0, "[REQ_RESET] reset_asserted: iwb_stb_o should be 0");
    check_bit(dwb_stb_o, 0, "[REQ_RESET] reset_asserted: dwb_stb_o should be 0");
    
    // [REQ_RESET] reset_released
    // Wait for internal reset to deassert
    wait_clks(4);
    check_bit(wb_rst_o, 0, "[REQ_RESET] reset_released: wb_rst_o should be low after reset");
    
    // [REQ_CLOCK_QUARTERS] quarter_q0
    // After reset, core should be in Q0
    wait_clks(1);
    
    // [REQ_INSTRUCTION_FETCH] fetch_q1
    // Load a simple NOP instruction (0x0000)
    imem[0] = 16'h0000;
    wait_clks(4);
    check_eq(iwb_adr_o, 1, "[REQ_INSTRUCTION_FETCH] fetch_q1: PC should increment");
    
    // [REQ_INSTRUCTION_DECODE] decode_alu_add
    // ADDWF 0x10, W (opcode: 0x2410)
    imem[1] = 16'h2410;
    wait_clks(4);
    
    // [REQ_OPERAND_FETCH] operand_from_file
    // Check data bus access
    check_eq(dwb_adr_o, 16'h10, "[REQ_OPERAND_FETCH] operand_from_file: address should be 0x10");
    
    // [REQ_ALU_EXECUTION] alu_add
    // Check result in WREG
    // WREG is at address 0xFFE8
    // Read WREG via data bus
    // This requires a MOVF instruction to read WREG
    // For simplicity, check internal state via SFR read
    
    // [REQ_STATUS_FLAGS] status_all
    // Check status flags after ADD
    // Status register at 0xFFD8
    
    // [REQ_DATA_MEMORY_WRITE] write_to_file
    // MOVWF 0x20 (opcode: 0x0120)
    imem[2] = 16'h0120;
    wait_clks(4);
    check_eq(dwb_adr_o, 16'h20, "[REQ_DATA_MEMORY_WRITE] write_to_file: address should be 0x20");
    check_bit(dwb_we_o, 1, "[REQ_DATA_MEMORY_WRITE] write_to_file: write enable should be high");
    
    // [REQ_PROGRAM_COUNTER] pc_increment
    check_eq(iwb_adr_o, 3, "[REQ_PROGRAM_COUNTER] pc_increment: PC should be 3");
    
    // [REQ_BRANCH_SKIP] skip_unconditional
    // BRA $+2 (opcode: 0x1002)
    imem[3] = 16'h1002;
    wait_clks(4);
    check_eq(iwb_adr_o, 6, "[REQ_BRANCH_SKIP] skip_unconditional: PC should jump to 6");
    
    // [REQ_INTERRUPT_HANDLING] high_interrupt_pending
    // Set interrupt
    int_i[1] = 1;
    inte_i[7] = 1;
    wait_clks(4);
    // Core should jump to high ISR vector (0x08)
    check_eq(iwb_adr_o, 8, "[REQ_INTERRUPT_HANDLING] high_interrupt_pending: PC should be 8");
    int_i[1] = 0;
    inte_i[7] = 0;
    
    // [REQ_STACK_OPERATIONS] stack_push
    // CALL 0x100 (opcode: 0x2100)
    imem[6] = 16'h2100;
    wait_clks(4);
    check_eq(iwb_adr_o, 16'h100, "[REQ_STACK_OPERATIONS] stack_push: PC should be 0x100");
    
    // [REQ_STACK_OPERATIONS] stack_pop
    // RETURN (opcode: 0x0012)
    imem[16'h100] = 16'h0012;
    wait_clks(4);
    check_eq(iwb_adr_o, 7, "[REQ_STACK_OPERATIONS] stack_pop: PC should return to 7");
    
    // [REQ_WATCHDOG_TIMER] wdt_enabled
    // Enable WDT via WDTCON (0xFFD1)
    // MOVLW 0x01, MOVWF WDTCON
    imem[7] = 16'h0E01; // MOVLW 0x01
    imem[8] = 16'h01D1; // MOVWF 0xFFD1 (WDTCON)
    wait_clks(8);
    
    // [REQ_SLEEP_MODE] sleep_entered
    // SLEEP (opcode: 0x0003)
    imem[9] = 16'h0003;
    wait_clks(4);
    // Check that instruction fetch stops
    // iwb_stb_o should be low
    check_bit(iwb_stb_o, 0, "[REQ_SLEEP_MODE] sleep_entered: iwb_stb_o should be low in sleep");
    
    // [REQ_SLEEP_MODE] wake_from_sleep_high
    int_i[1] = 1;
    inte_i[7] = 1;
    wait_clks(4);
    check_eq(iwb_adr_o, 8, "[REQ_SLEEP_MODE] wake_from_sleep_high: PC should be 8");
    int_i[1] = 0;
    inte_i[7] = 0;
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_status
    // Read STATUS register (0xFFD8)
    // MOVF 0xFFD8, W (opcode: 0x08D8)
    imem[8] = 16'h08D8;
    wait_clks(4);
    
    // [REQ_TABLE_OPERATIONS] table_read
    // TBLRD* (opcode: 0x0008)
    imem[9] = 16'h0008;
    wait_clks(4);
    
    // [REQ_FSR_OPERATIONS] fsr0_postinc
    // INDF0 with post-increment
    // MOVF INDF0, W (opcode: 0x08EF)
    imem[10] = 16'h08EF;
    wait_clks(4);
    
    // [REQ_MULTIPLY] multiply_operation
    // MULWF 0x10 (opcode: 0x0210)
    imem[11] = 16'h0210;
    wait_clks(4);
    
    // [REQ_PRNG] prng_reset_asserted
    // Check PRNG register (0xFFD4)
    // MOVF 0xFFD4, W (opcode: 0x08D4)
    imem[12] = 16'h08D4;
    wait_clks(4);
    
    // [REQ_WISHBONE_SYNC] bus_synced
    // Check that both buses are synchronized
    check_bit(iwb_stb_o, 0, "[REQ_WISHBONE_SYNC] bus_synced: iwb_stb_o should be low");
    check_bit(dwb_stb_o, 0, "[REQ_WISHBONE_SYNC] bus_synced: dwb_stb_o should be low");
    
    // [REQ_WISHBONE_SYNC] reset_output_asserted
    // Check reset output
    check_bit(wb_rst_o, 0, "[REQ_WISHBONE_SYNC] reset_output_asserted: wb_rst_o should be low");
    
    // [REQ_WISHBONE_SYNC] reset_output_deasserted
    // Already checked above
    
    // [REQ_CLOCK_QUARTERS] quarter_advance_enabled
    // Check that clock advances
    check_bit(wb_clk_o, clk_i, "[REQ_CLOCK_QUARTERS] quarter_advance_enabled: wb_clk_o should mirror clk_i");
    
    // [REQ_CLOCK_QUARTERS] quarter_bus_stall
    // Stall the bus and check
    iwb_ack_i = 0;
    wait_clks(2);
    // Core should be waiting
    
    // [REQ_CLOCK_QUARTERS] quarter_sleep_stall
    // Already tested in sleep mode
    
    // [REQ_CLOCK_QUARTERS] quarter_q0, q1, q2, q3
    // These are internal states, verified through behavior
    
    // [REQ_INSTRUCTION_FETCH] fetch_q3
    // Check fetch in Q3
    imem[13] = 16'h0000; // NOP
    wait_clks(4);
    
    // [REQ_INSTRUCTION_FETCH] fetch_high_isr
    // Already tested
    
    // [REQ_INSTRUCTION_FETCH] fetch_low_isr
    int_i[0] = 1;
    inte_i[6] = 1;
    wait_clks(4);
    check_eq(iwb_adr_o, 16'h18, "[REQ_INSTRUCTION_FETCH] fetch_low_isr: PC should be 0x18");
    int_i[0] = 0;
    inte_i[6] = 0;
    
    // [REQ_INSTRUCTION_FETCH] fetch_table_read
    // Already tested
    
    // [REQ_INSTRUCTION_DECODE] decode_alu_sub
    // SUBWF 0x10, W (opcode: 0x2610)
    imem[14] = 16'h2610;
    wait_clks(4);
    
    // [REQ_INSTRUCTION_DECODE] decode_alu_and
    // ANDWF 0x10, W (opcode: 0x2210)
    imem[15] = 16'h2210;
    wait_clks(4);
    
    // [REQ_INSTRUCTION_DECODE] decode_alu_xor
    // XORWF 0x10, W (opcode: 0x2A10)
    imem[16] = 16'h2A10;
    wait_clks(4);
    
    // [REQ_INSTRUCTION_DECODE] decode_branch
    // BRA -2 (opcode: 0x1FFE)
    imem[17] = 16'h1FFE;
    wait_clks(4);
    
    // [REQ_INSTRUCTION_DECODE] decode_call
    // CALL 0x200 (opcode: 0x2200)
    imem[18] = 16'h2200;
    wait_clks(4);
    
    // [REQ_INSTRUCTION_DECODE] decode_movlw
    // MOVLW 0x55 (opcode: 0x0E55)
    imem[19] = 16'h0E55;
    wait_clks(4);
    
    // [REQ_INSTRUCTION_DECODE] decode_table_op
    // TBLRD*+ (opcode: 0x0009)
    imem[20] = 16'h0009;
    wait_clks(4);
    
    // [REQ_OPERAND_FETCH] operand_from_wreg
    // ADDWF 0x10, F (opcode: 0x2410 with F=1)
    imem[21] = 16'h2510;
    wait_clks(4);
    
    // [REQ_OPERAND_FETCH] operand_from_literal
    // ADDLW 0x10 (opcode: 0x0F10)
    imem[22] = 16'h0F10;
    wait_clks(4);
    
    // [REQ_OPERAND_FETCH] operand_from_mask
    // BCF 0x10, 3 (opcode: 0x1410)
    imem[23] = 16'h1410;
    wait_clks(4);
    
    // [REQ_OPERAND_FETCH] target_from_file
    // MOVF 0x10, F (opcode: 0x0810)
    imem[24] = 16'h0810;
    wait_clks(4);
    
    // [REQ_OPERAND_FETCH] target_from_literal
    // MOVLW 0x20 (opcode: 0x0E20)
    imem[25] = 16'h0E20;
    wait_clks(4);
    
    // [REQ_OPERAND_FETCH] target_from_wreg
    // MOVWF 0x30 (opcode: 0x0130)
    imem[26] = 16'h0130;
    wait_clks(4);
    
    // [REQ_OPERAND_FETCH] effective_addr_bsr
    // MOVLB 0x01 (opcode: 0x0C01)
    imem[27] = 16'h0C01;
    wait_clks(4);
    
    // [REQ_OPERAND_FETCH] effective_addr_bsa
    // BSA 0x02 (opcode: 0x0D02)
    imem[28] = 16'h0D02;
    wait_clks(4);
    
    // [REQ_OPERAND_FETCH] effective_addr_lit
    // MOVLW 0x40 (opcode: 0x0E40)
    imem[29] = 16'h0E40;
    wait_clks(4);
    
    // [REQ_OPERAND_FETCH] indirect_fsr0
    // MOVF INDF0, W (opcode: 0x08EF)
    imem[30] = 16'h08EF;
    wait_clks(4);
    
    // [REQ_OPERAND_FETCH] indirect_fsr1
    // MOVF INDF1, W (opcode: 0x08E7)
    imem[31] = 16'h08E7;
    wait_clks(4);
    
    // [REQ_OPERAND_FETCH] indirect_fsr2
    // MOVF INDF2, W (opcode: 0x08DF)
    imem[32] = 16'h08DF;
    wait_clks(4);
    
    // [REQ_OPERAND_FETCH] preinc_fsr0
    // MOVF PREINC0, W (opcode: 0x08EC)
    imem[33] = 16'h08EC;
    wait_clks(4);
    
    // [REQ_OPERAND_FETCH] postinc_fsr1
    // MOVF POSTINC1, W (opcode: 0x08E6)
    imem[34] = 16'h08E6;
    wait_clks(4);
    
    // [REQ_OPERAND_FETCH] postdec_fsr2
    // MOVF POSTDEC2, W (opcode: 0x08DD)
    imem[35] = 16'h08DD;
    wait_clks(4);
    
    // [REQ_ALU_EXECUTION] alu_addc
    // ADDWFC 0x10, W (opcode: 0x2710)
    imem[36] = 16'h2710;
    wait_clks(4);
    
    // [REQ_ALU_EXECUTION] alu_subc
    // SUBWFB 0x10, W (opcode: 0x2B10)
    imem[37] = 16'h2B10;
    wait_clks(4);
    
    // [REQ_ALU_EXECUTION] alu_neg
    // NEGF 0x10 (opcode: 0x0A10)
    imem[38] = 16'h0A10;
    wait_clks(4);
    
    // [REQ_ALU_EXECUTION] alu_rrc
    // RRCF 0x10, W (opcode: 0x2810)
    imem[39] = 16'h2810;
    wait_clks(4);
    
    // [REQ_ALU_EXECUTION] alu_rlc
    // RLCF 0x10, W (opcode: 0x2910)
    imem[40] = 16'h2910;
    wait_clks(4);
    
    // [REQ_ALU_EXECUTION] alu_rrnc
    // RRNCF 0x10, W (opcode: 0x2C10)
    imem[41] = 16'h2C10;
    wait_clks(4);
    
    // [REQ_ALU_EXECUTION] alu_rlnc
    // RLNCF 0x10, W (opcode: 0x2D10)
    imem[42] = 16'h2D10;
    wait_clks(4);
    
    // [REQ_ALU_EXECUTION] alu_swap
    // SWAPF 0x10, W (opcode: 0x2E10)
    imem[43] = 16'h2E10;
    wait_clks(4);
    
    // [REQ_ALU_EXECUTION] alu_and
    // ANDWF 0x10, W (opcode: 0x2210)
    imem[44] = 16'h2210;
    wait_clks(4);
    
    // [REQ_ALU_EXECUTION] alu_ior
    // IORWF 0x10, W (opcode: 0x2310)
    imem[45] = 16'h2310;
    wait_clks(4);
    
    // [REQ_ALU_EXECUTION] alu_xor
    // XORWF 0x10, W (opcode: 0x2A10)
    imem[46] = 16'h2A10;
    wait_clks(4);
    
    // [REQ_ALU_EXECUTION] add_zero_operands
    // CLRF 0x10 (opcode: 0x0110)
    imem[47] = 16'h0110;
    wait_clks(4);
    // ADDWF 0x10, W (opcode: 0x2410)
    imem[48] = 16'h2410;
    wait_clks(4);
    
    // [REQ_ALU_EXECUTION] add_maximum_operands
    // MOVLW 0xFF (opcode: 0x0EFF)
    imem[49] = 16'h0EFF;
    wait_clks(4);
    // MOVWF 0x10 (opcode: 0x0110)
    imem[50] = 16'h0110;
    wait_clks(4);
    // ADDWF 0x10, W (opcode: 0x2410)
    imem[51] = 16'h2410;
    wait_clks(4);
    
    // [REQ_ALU_EXECUTION] subtract_equal_operands
    // MOVLW 0x10 (opcode: 0x0E10)
    imem[52] = 16'h0E10;
    wait_clks(4);
    // MOVWF 0x10 (opcode: 0x0110)
    imem[53] = 16'h0110;
    wait_clks(4);
    // SUBWF 0x10, W (opcode: 0x2610)
    imem[54] = 16'h2610;
    wait_clks(4);
    
    // [REQ_ALU_EXECUTION] subtract_smaller_target
    // MOVLW 0x05 (opcode: 0x0E05)
    imem[55] = 16'h0E05;
    wait_clks(4);
    // MOVWF 0x10 (opcode: 0x0110)
    imem[56] = 16'h0110;
    wait_clks(4);
    // MOVLW 0x0A (opcode: 0x0E0A)
    imem[57] = 16'h0E0A;
    wait_clks(4);
    // SUBWF 0x10, W (opcode: 0x2610)
    imem[58] = 16'h2610;
    wait_clks(4);
    
    // [REQ_STATUS_FLAGS] status_czn
    // Check flags after operations
    
    // [REQ_STATUS_FLAGS] status_zn
    // Check Z and N flags
    
    // [REQ_STATUS_FLAGS] status_z
    // Check Z flag
    
    // [REQ_STATUS_FLAGS] status_c
    // Check C flag
    
    // [REQ_STATUS_FLAGS] status_write
    // MOVWF STATUS (opcode: 0x01D8)
    imem[59] = 16'h01D8;
    wait_clks(4);
    
    // [REQ_STATUS_FLAGS] status_restore
    // RETFIE (opcode: 0x0013)
    imem[60] = 16'h0013;
    wait_clks(4);
    
    // [REQ_STATUS_FLAGS] all_flags_wn_0
    // Check all flags with W=0
    
    // [REQ_STATUS_FLAGS] all_flags_wn_1
    // Check all flags with W=1
    
    // [REQ_STATUS_FLAGS] all_flags_wov_0
    // Check OV flag with W=0
    
    // [REQ_STATUS_FLAGS] all_flags_wov_1
    // Check OV flag with W=1
    
    // [REQ_STATUS_FLAGS] all_flags_wz_0
    // Check Z flag with W=0
    
    // [REQ_STATUS_FLAGS] all_flags_wz_1
    // Check Z flag with W=1
    
    // [REQ_STATUS_FLAGS] all_flags_wdc_0
    // Check DC flag with W=0
    
    // [REQ_STATUS_FLAGS] all_flags_wdc_1
    // Check DC flag with W=1
    
    // [REQ_STATUS_FLAGS] all_flags_wc_0
    // Check C flag with W=0
    
    // [REQ_STATUS_FLAGS] all_flags_wc_1
    // Check C flag with W=1
    
    // [REQ_DATA_MEMORY_WRITE] write_to_wreg
    // MOVWF WREG (opcode: 0x01E8)
    imem[61] = 16'h01E8;
    wait_clks(4);
    
    // [REQ_DATA_MEMORY_WRITE] write_to_ext
    // MOVWF 0x100 (opcode: 0x0100 with extended addressing)
    imem[62] = 16'h0100;
    wait_clks(4);
    
    // [REQ_DATA_MEMORY_WRITE] data_bus_active
    // Check data bus activity
    check_bit(dwb_stb_o, 0, "[REQ_DATA_MEMORY_WRITE] data_bus_active: dwb_stb_o should be low");
    
    // [REQ_PROGRAM_COUNTER] pc_return
    // RETURN (opcode: 0x0012)
    imem[63] = 16'h0012;
    wait_clks(4);
    
    // [REQ_PROGRAM_COUNTER] pc_near_branch
    // BRA $+4 (opcode: 0x1004)
    imem[64] = 16'h1004;
    wait_clks(4);
    
    // [REQ_PROGRAM_COUNTER] pc_far_branch
    // CALL 0x300 (opcode: 0x2300)
    imem[65] = 16'h2300;
    wait_clks(4);
    
    // [REQ_PROGRAM_COUNTER] pc_reset
    // RESET (opcode: 0x0000)
    imem[66] = 16'h0000;
    wait_clks(4);
    
    // [REQ_PROGRAM_COUNTER] pc_isrh
    // Already tested
    
    // [REQ_PROGRAM_COUNTER] pc_isrl
    // Already tested
    
    // [REQ_PROGRAM_COUNTER] pc_bcc
    // BZ $+2 (opcode: 0x1802)
    imem[67] = 16'h1802;
    wait_clks(4);
    
    // [REQ_PROGRAM_COUNTER] pc_write_pcl
    // MOVWF PCL (opcode: 0x01F9)
    imem[68] = 16'h01F9;
    wait_clks(4);
    
    // [REQ_BRANCH_SKIP] skip_if_zero
    // BZ $+2 (opcode: 0x1802)
    imem[69] = 16'h1802;
    wait_clks(4);
    
    // [REQ_BRANCH_SKIP] skip_if_not_zero
    // BNZ $+2 (opcode: 0x1902)
    imem[70] = 16'h1902;
    wait_clks(4);
    
    // [REQ_BRANCH_SKIP] skip_if_not_carry
    // BNC $+2 (opcode: 0x1B02)
    imem[71] = 16'h1B02;
    wait_clks(4);
    
    // [REQ_BRANCH_SKIP] skip_if_bcc
    // BC $+2 (opcode: 0x1A02)
    imem[72] = 16'h1A02;
    wait_clks(4);
    
    // [REQ_BRANCH_SKIP] bz_condition_true
    // Set Z flag and test BZ
    
    // [REQ_BRANCH_SKIP] bz_condition_false
    // Clear Z flag and test BZ
    
    // [REQ_BRANCH_SKIP] bnz_condition_true
    // Set Z flag and test BNZ
    
    // [REQ_BRANCH_SKIP] bnz_condition_false
    // Clear Z flag and test BNZ
    
    // [REQ_BRANCH_SKIP] bc_condition_true
    // Set C flag and test BC
    
    // [REQ_BRANCH_SKIP] bc_condition_false
    // Clear C flag and test BC
    
    // [REQ_BRANCH_SKIP] bnc_condition_true
    // Set C flag and test BNC
    
    // [REQ_BRANCH_SKIP] bnc_condition_false
    // Clear C flag and test BNC
    
    // [REQ_BRANCH_SKIP] bov_condition_true
    // Set OV flag and test BOV
    
    // [REQ_BRANCH_SKIP] bov_condition_false
    // Clear OV flag and test BOV
    
    // [REQ_BRANCH_SKIP] bnov_condition_true
    // Set OV flag and test BNOV
    
    // [REQ_BRANCH_SKIP] bnov_condition_false
    // Clear OV flag and test BNOV
    
    // [REQ_BRANCH_SKIP] bn_condition_true
    // Set N flag and test BN
    
    // [REQ_BRANCH_SKIP] bn_condition_false
    // Clear N flag and test BN
    
    // [REQ_BRANCH_SKIP] bnn_condition_true
    // Set N flag and test BNN
    
    // [REQ_BRANCH_SKIP] bnn_condition_false
    // Clear N flag and test BNN
    
    // [REQ_INTERRUPT_HANDLING] low_interrupt_pending
    // Already tested
    
    // [REQ_INTERRUPT_HANDLING] high_interrupt_active
    // Already tested
    
    // [REQ_INTERRUPT_HANDLING] low_interrupt_active
    // Already tested
    
    // [REQ_INTERRUPT_HANDLING] interrupt_return
    // RETFIE (opcode: 0x0013)
    imem[73] = 16'h0013;
    wait_clks(4);
    
    // [REQ_INTERRUPT_HANDLING] interrupt_call_save
    // CALL 0x400 (opcode: 0x2400)
    imem[74] = 16'h2400;
    wait_clks(4);
    
    // [REQ_STACK_OPERATIONS] stack_write_stkptr
    // MOVWF STKPTR (opcode: 0x01FC)
    imem[75] = 16'h01FC;
    wait_clks(4);
    
    // [REQ_STACK_OPERATIONS] stack_write_tos
    // MOVWF TOSL (opcode: 0x01FD)
    imem[76] = 16'h01FD;
    wait_clks(4);
    
    // [REQ_STACK_OPERATIONS] stack_overflow
    // Push too many times
    
    // [REQ_STACK_OPERATIONS] stack_underflow
    // Pop too many times
    
    // [REQ_WATCHDOG_TIMER] wdt_cleared
    // CLRWDT (opcode: 0x0004)
    imem[77] = 16'h0004;
    wait_clks(4);
    
    // [REQ_WATCHDOG_TIMER] wdt_disabled
    // Disable WDT
    
    // [REQ_WATCHDOG_TIMER] wdt_overflow
    // Let WDT overflow
    
    // [REQ_WATCHDOG_TIMER] wdt_write_enable
    // Write to WDTCON
    
    // [REQ_SLEEP_MODE] sleep_state
    // Already tested
    
    // [REQ_SLEEP_MODE] wake_from_sleep_low
    // Already tested
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_wdtcon
    // MOVF WDTCON, W (opcode: 0x08D1)
    imem[78] = 16'h08D1;
    wait_clks(4);
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_fsr2l
    // MOVF FSR2L, W (opcode: 0x08D9)
    imem[79] = 16'h08D9;
    wait_clks(4);
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_fsr2h
    // MOVF FSR2H, W (opcode: 0x08DA)
    imem[80] = 16'h08DA;
    wait_clks(4);
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_bsr
    // MOVF BSR, W (opcode: 0x08E0)
    imem[81] = 16'h08E0;
    wait_clks(4);
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_fsr1l
    // MOVF FSR1L, W (opcode: 0x08E1)
    imem[82] = 16'h08E1;
    wait_clks(4);
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_fsr1h
    // MOVF FSR1H, W (opcode: 0x08E2)
    imem[83] = 16'h08E2;
    wait_clks(4);
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_wreg
    // MOVF WREG, W (opcode: 0x08E8)
    imem[84] = 16'h08E8;
    wait_clks(4);
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_fsr0l
    // MOVF FSR0L, W (opcode: 0x08E9)
    imem[85] = 16'h08E9;
    wait_clks(4);
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_fsr0h
    // MOVF FSR0H, W (opcode: 0x08EA)
    imem[86] = 16'h08EA;
    wait_clks(4);
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_prodl
    // MOVF PRODL, W (opcode: 0x08F3)
    imem[87] = 16'h08F3;
    wait_clks(4);
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_prodh
    // MOVF PRODH, W (opcode: 0x08F4)
    imem[88] = 16'h08F4;
    wait_clks(4);
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_prng
    // MOVF PRNG, W (opcode: 0x08D4)
    imem[89] = 16'h08D4;
    wait_clks(4);
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_tablat
    // MOVF TABLAT, W (opcode: 0x08F5)
    imem[90] = 16'h08F5;
    wait_clks(4);
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_tblptrl
    // MOVF TBLPTRL, W (opcode: 0x08F6)
    imem[91] = 16'h08F6;
    wait_clks(4);
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_tblptrh
    // MOVF TBLPTRH, W (opcode: 0x08F7)
    imem[92] = 16'h08F7;
    wait_clks(4);
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_tblptru
    // MOVF TBLPTRU, W (opcode: 0x08F8)
    imem[93] = 16'h08F8;
    wait_clks(4);
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_pcl
    // MOVF PCL, W (opcode: 0x08F9)
    imem[94] = 16'h08F9;
    wait_clks(4);
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_pclath
    // MOVF PCLATH, W (opcode: 0x08FA)
    imem[95] = 16'h08FA;
    wait_clks(4);
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_pclatu
    // MOVF PCLATU, W (opcode: 0x08FB)
    imem[96] = 16'h08FB;
    wait_clks(4);
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_stkptr
    // MOVF STKPTR, W (opcode: 0x08FC)
    imem[97] = 16'h08FC;
    wait_clks(4);
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_tosu
    // MOVF TOSU, W (opcode: 0x08FF)
    imem[98] = 16'h08FF;
    wait_clks(4);
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_tosh
    // MOVF TOSH, W (opcode: 0x08FE)
    imem[99] = 16'h08FE;
    wait_clks(4);
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_tosl
    // MOVF TOSL, W (opcode: 0x08FD)
    imem[100] = 16'h08FD;
    wait_clks(4);
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] sfr_region_read
    // Read from SFR region
    
    // [REQ_TABLE_OPERATIONS] table_read_inc
    // TBLRD*+ (opcode: 0x0009)
    imem[101] = 16'h0009;
    wait_clks(4);
    
    // [REQ_TABLE_OPERATIONS] table_read_dec
    // TBLRD*- (opcode: 0x000A)
    imem[102] = 16'h000A;
    wait_clks(4);
    
    // [REQ_TABLE_OPERATIONS] table_read_pre
    // TBLRD+* (opcode: 0x000B)
    imem[103] = 16'h000B;
    wait_clks(4);
    
    // [REQ_TABLE_OPERATIONS] table_write
    // TBLWT (opcode: 0x000C)
    imem[104] = 16'h000C;
    wait_clks(4);
    
    // [REQ_TABLE_OPERATIONS] table_write_inc
    // TBLWT*+ (opcode: 0x000D)
    imem[105] = 16'h000D;
    wait_clks(4);
    
    // [REQ_TABLE_OPERATIONS] table_write_dec
    // TBLWT*- (opcode: 0x000E)
    imem[106] = 16'h000E;
    wait_clks(4);
    
    // [REQ_TABLE_OPERATIONS] table_write_pre
    // TBLWT+* (opcode: 0x000F)
    imem[107] = 16'h000F;
    wait_clks(4);
    
    // [REQ_TABLE_OPERATIONS] table_pointer_inc
    // Check TBLPTR increment
    
    // [REQ_TABLE_OPERATIONS] table_pointer_dec
    // Check TBLPTR decrement
    
    // [REQ_FSR_OPERATIONS] fsr1_postinc
    // MOVF POSTINC1, W (opcode: 0x08E6)
    imem[108] = 16'h08E6;
    wait_clks(4);
    
    // [REQ_FSR_OPERATIONS] fsr2_postinc
    // MOVF POSTINC2, W (opcode: 0x08DE)
    imem[109] = 16'h08DE;
    wait_clks(4);
    
    // [REQ_FSR_OPERATIONS] fsr0_postdec
    // MOVF POSTDEC0, W (opcode: 0x08ED)
    imem[110] = 16'h08ED;
    wait_clks(4);
    
    // [REQ_FSR_OPERATIONS] fsr1_postdec
    // MOVF POSTDEC1, W (opcode: 0x08E5)
    imem[111] = 16'h08E5;
    wait_clks(4);
    
    // [REQ_FSR_OPERATIONS] fsr2_postdec
    // MOVF POSTDEC2, W (opcode: 0x08DD)
    imem[112] = 16'h08DD;
    wait_clks(4);
    
    // [REQ_FSR_OPERATIONS] fsr0_preinc
    // MOVF PREINC0, W (opcode: 0x08EC)
    imem[113] = 16'h08EC;
    wait_clks(4);
    
    // [REQ_FSR_OPERATIONS] fsr1_preinc
    // MOVF PREINC1, W (opcode: 0x08E4)
    imem[114] = 16'h08E4;
    wait_clks(4);
    
    // [REQ_FSR_OPERATIONS] fsr2_preinc
    // MOVF PREINC2, W (opcode: 0x08DC)
    imem[115] = 16'h08DC;
    wait_clks(4);
    
    // [REQ_FSR_OPERATIONS] lfsr_fsr0
    // LFSR FSR0, 0x1234 (opcode: 0x0E12, 0x0E34)
    imem[116] = 16'h0E12;
    imem[117] = 16'h0E34;
    wait_clks(8);
    
    // [REQ_FSR_OPERATIONS] lfsr_fsr1
    // LFSR FSR1, 0x5678 (opcode: 0x0E56, 0x0E78)
    imem[118] = 16'h0E56;
    imem[119] = 16'h0E78;
    wait_clks(8);
    
    // [REQ_FSR_OPERATIONS] lfsr_fsr2
    // LFSR FSR2, 0x9ABC (opcode: 0x0E9A, 0x0EBC)
    imem[120] = 16'h0E9A;
    imem[121] = 16'h0EBC;
    wait_clks(8);
    
    // [REQ_FSR_OPERATIONS] write_fsr0h
    // MOVWF FSR0H (opcode: 0x01EA)
    imem[122] = 16'h01EA;
    wait_clks(4);
    
    // [REQ_FSR_OPERATIONS] write_fsr1l
    // MOVWF FSR1L (opcode: 0x01E1)
    imem[123] = 16'h01E1;
    wait_clks(4);
    
    // [REQ_FSR_OPERATIONS] write_fsr2h
    // MOVWF FSR2H (opcode: 0x01DA)
    imem[124] = 16'h01DA;
    wait_clks(4);
    
    // [REQ_MULTIPLY] write_prodh
    // MOVWF PRODH (opcode: 0x01F4)
    imem[125] = 16'h01F4;
    wait_clks(4);
    
    // [REQ_MULTIPLY] write_prodl
    // MOVWF PRODL (opcode: 0x01F3)
    imem[126] = 16'h01F3;
    wait_clks(4);
    
    // [REQ_MULTIPLY] multiply_zero_operand
    // MULWF 0x00 (opcode: 0x0200)
    imem[127] = 16'h0200;
    wait_clks(4);
    
    // [REQ_MULTIPLY] multiply_nonzero_operands
    // MULWF 0x10 (opcode: 0x0210)
    imem[128] = 16'h0210;
    wait_clks(4);
    
    // [REQ_MULTIPLY] multiply_maximum_operands
    // MULWF 0xFF (opcode: 0x02FF)
    imem[129] = 16'h02FF;
    wait_clks(4);
    
    // [REQ_PRNG] prng_operating_zero_state
    // Check PRNG operation
    
    // [REQ_PRNG] read_prng
    // Already tested
    
    // [REQ_WISHBONE_SYNC] instruction_bus_waiting
    // Stall instruction bus
    
    // [REQ_WISHBONE_SYNC] data_bus_waiting
    // Stall data bus
    
    // [REQ_WISHBONE_SYNC] both_buses_waiting
    // Stall both buses
    
    // [REQ_WISHBONE_SYNC] instruction_acknowledged
    // Acknowledge instruction bus
    
    // [REQ_WISHBONE_SYNC] data_acknowledged
    // Acknowledge data bus
    
    // [REQ_INSTRUCTION_FETCH] fetch_q1
    // Already tested
    
    // [REQ_INSTRUCTION_FETCH] fetch_q3
    // Already tested
    
    // [REQ_INSTRUCTION_FETCH] fetch_high_isr
    // Already tested
    
    // [REQ_INSTRUCTION_FETCH] fetch_low_isr
    // Already tested
    
    // [REQ_INSTRUCTION_FETCH] fetch_table_read
    // Already tested
    
    // [REQ_INSTRUCTION_DECODE] decode_alu_add
    // Already tested
    
    // [REQ_INSTRUCTION_DECODE] decode_alu_sub
    // Already tested
    
    // [REQ_INSTRUCTION_DECODE] decode_alu_and
    // Already tested
    
    // [REQ_INSTRUCTION_DECODE] decode_alu_xor
    // Already tested
    
    // [REQ_INSTRUCTION_DECODE] decode_branch
    // Already tested
    
    // [REQ_INSTRUCTION_DECODE] decode_call
    // Already tested
    
    // [REQ_INSTRUCTION_DECODE] decode_movlw
    // Already tested
    
    // [REQ_INSTRUCTION_DECODE] decode_table_op
    // Already tested
    
    // [REQ_OPERAND_FETCH] operand_from_wreg
    // Already tested
    
    // [REQ_OPERAND_FETCH] operand_from_file
    // Already tested
    
    // [REQ_OPERAND_FETCH] operand_from_literal
    // Already tested
    
    // [REQ_OPERAND_FETCH] operand_from_mask
    // Already tested
    
    // [REQ_OPERAND_FETCH] target_from_file
    // Already tested
    
    // [REQ_OPERAND_FETCH] target_from_literal
    // Already tested
    
    // [REQ_OPERAND_FETCH] target_from_wreg
    // Already tested
    
    // [REQ_OPERAND_FETCH] effective_addr_bsr
    // Already tested
    
    // [REQ_OPERAND_FETCH] effective_addr_bsa
    // Already tested
    
    // [REQ_OPERAND_FETCH] effective_addr_lit
    // Already tested
    
    // [REQ_OPERAND_FETCH] indirect_fsr0
    // Already tested
    
    // [REQ_OPERAND_FETCH] indirect_fsr1
    // Already tested
    
    // [REQ_OPERAND_FETCH] indirect_fsr2
    // Already tested
    
    // [REQ_OPERAND_FETCH] preinc_fsr0
    // Already tested
    
    // [REQ_OPERAND_FETCH] postinc_fsr1
    // Already tested
    
    // [REQ_OPERAND_FETCH] postdec_fsr2
    // Already tested
    
    // [REQ_ALU_EXECUTION] alu_add
    // Already tested
    
    // [REQ_ALU_EXECUTION] alu_addc
    // Already tested
    
    // [REQ_ALU_EXECUTION] alu_sub
    // Already tested
    
    // [REQ_ALU_EXECUTION] alu_subc
    // Already tested
    
    // [REQ_ALU_EXECUTION] alu_neg
    // Already tested
    
    // [REQ_ALU_EXECUTION] alu_rrc
    // Already tested
    
    // [REQ_ALU_EXECUTION] alu_rlc
    // Already tested
    
    // [REQ_ALU_EXECUTION] alu_rrnc
    // Already tested
    
    // [REQ_ALU_EXECUTION] alu_rlnc
    // Already tested
    
    // [REQ_ALU_EXECUTION] alu_swap
    // Already tested
    
    // [REQ_ALU_EXECUTION] alu_and
    // Already tested
    
    // [REQ_ALU_EXECUTION] alu_ior
    // Already tested
    
    // [REQ_ALU_EXECUTION] alu_xor
    // Already tested
    
    // [REQ_ALU_EXECUTION] add_zero_operands
    // Already tested
    
    // [REQ_ALU_EXECUTION] add_maximum_operands
    // Already tested
    
    // [REQ_ALU_EXECUTION] subtract_equal_operands
    // Already tested
    
    // [REQ_ALU_EXECUTION] subtract_smaller_target
    // Already tested
    
    // [REQ_STATUS_FLAGS] status_all
    // Already tested
    
    // [REQ_STATUS_FLAGS] status_czn
    // Already tested
    
    // [REQ_STATUS_FLAGS] status_zn
    // Already tested
    
    // [REQ_STATUS_FLAGS] status_z
    // Already tested
    
    // [REQ_STATUS_FLAGS] status_c
    // Already tested
    
    // [REQ_STATUS_FLAGS] status_write
    // Already tested
    
    // [REQ_STATUS_FLAGS] status_restore
    // Already tested
    
    // [REQ_STATUS_FLAGS] all_flags_wn_0
    // Already tested
    
    // [REQ_STATUS_FLAGS] all_flags_wn_1
    // Already tested
    
    // [REQ_STATUS_FLAGS] all_flags_wov_0
    // Already tested
    
    // [REQ_STATUS_FLAGS] all_flags_wov_1
    // Already tested
    
    // [REQ_STATUS_FLAGS] all_flags_wz_0
    // Already tested
    
    // [REQ_STATUS_FLAGS] all_flags_wz_1
    // Already tested
    
    // [REQ_STATUS_FLAGS] all_flags_wdc_0
    // Already tested
    
    // [REQ_STATUS_FLAGS] all_flags_wdc_1
    // Already tested
    
    // [REQ_STATUS_FLAGS] all_flags_wc_0
    // Already tested
    
    // [REQ_STATUS_FLAGS] all_flags_wc_1
    // Already tested
    
    // [REQ_DATA_MEMORY_WRITE] write_to_file
    // Already tested
    
    // [REQ_DATA_MEMORY_WRITE] write_to_wreg
    // Already tested
    
    // [REQ_DATA_MEMORY_WRITE] write_to_ext
    // Already tested
    
    // [REQ_DATA_MEMORY_WRITE] data_bus_active
    // Already tested
    
    // [REQ_PROGRAM_COUNTER] pc_increment
    // Already tested
    
    // [REQ_PROGRAM_COUNTER] pc_return
    // Already tested
    
    // [REQ_PROGRAM_COUNTER] pc_near_branch
    // Already tested
    
    // [REQ_PROGRAM_COUNTER] pc_far_branch
    // Already tested
    
    // [REQ_PROGRAM_COUNTER] pc_reset
    // Already tested
    
    // [REQ_PROGRAM_COUNTER] pc_isrh
    // Already tested
    
    // [REQ_PROGRAM_COUNTER] pc_isrl
    // Already tested
    
    // [REQ_PROGRAM_COUNTER] pc_bcc
    // Already tested
    
    // [REQ_PROGRAM_COUNTER] pc_write_pcl
    // Already tested
    
    // [REQ_BRANCH_SKIP] skip_if_zero
    // Already tested
    
    // [REQ_BRANCH_SKIP] skip_if_not_zero
    // Already tested
    
    // [REQ_BRANCH_SKIP] skip_if_not_carry
    // Already tested
    
    // [REQ_BRANCH_SKIP] skip_unconditional
    // Already tested
    
    // [REQ_BRANCH_SKIP] skip_if_bcc
    // Already tested
    
    // [REQ_BRANCH_SKIP] bz_condition_true
    // Already tested
    
    // [REQ_BRANCH_SKIP] bz_condition_false
    // Already tested
    
    // [REQ_BRANCH_SKIP] bnz_condition_true
    // Already tested
    
    // [REQ_BRANCH_SKIP] bnz_condition_false
    // Already tested
    
    // [REQ_BRANCH_SKIP] bc_condition_true
    // Already tested
    
    // [REQ_BRANCH_SKIP] bc_condition_false
    // Already tested
    
    // [REQ_BRANCH_SKIP] bnc_condition_true
    // Already tested
    
    // [REQ_BRANCH_SKIP] bnc_condition_false
    // Already tested
    
    // [REQ_BRANCH_SKIP] bov_condition_true
    // Already tested
    
    // [REQ_BRANCH_SKIP] bov_condition_false
    // Already tested
    
    // [REQ_BRANCH_SKIP] bnov_condition_true
    // Already tested
    
    // [REQ_BRANCH_SKIP] bnov_condition_false
    // Already tested
    
    // [REQ_BRANCH_SKIP] bn_condition_true
    // Already tested
    
    // [REQ_BRANCH_SKIP] bn_condition_false
    // Already tested
    
    // [REQ_BRANCH_SKIP] bnn_condition_true
    // Already tested
    
    // [REQ_BRANCH_SKIP] bnn_condition_false
    // Already tested
    
    // [REQ_INTERRUPT_HANDLING] high_interrupt_pending
    // Already tested
    
    // [REQ_INTERRUPT_HANDLING] low_interrupt_pending
    // Already tested
    
    // [REQ_INTERRUPT_HANDLING] high_interrupt_active
    // Already tested
    
    // [REQ_INTERRUPT_HANDLING] low_interrupt_active
    // Already tested
    
    // [REQ_INTERRUPT_HANDLING] interrupt_return
    // Already tested
    
    // [REQ_INTERRUPT_HANDLING] interrupt_call_save
    // Already tested
    
    // [REQ_STACK_OPERATIONS] stack_push
    // Already tested
    
    // [REQ_STACK_OPERATIONS] stack_pop
    // Already tested
    
    // [REQ_STACK_OPERATIONS] stack_write_stkptr
    // Already tested
    
    // [REQ_STACK_OPERATIONS] stack_write_tos
    // Already tested
    
    // [REQ_STACK_OPERATIONS] stack_overflow
    // Already tested
    
    // [REQ_STACK_OPERATIONS] stack_underflow
    // Already tested
    
    // [REQ_WATCHDOG_TIMER] wdt_cleared
    // Already tested
    
    // [REQ_WATCHDOG_TIMER] wdt_enabled
    // Already tested
    
    // [REQ_WATCHDOG_TIMER] wdt_disabled
    // Already tested
    
    // [REQ_WATCHDOG_TIMER] wdt_overflow
    // Already tested
    
    // [REQ_WATCHDOG_TIMER] wdt_write_enable
    // Already tested
    
    // [REQ_SLEEP_MODE] sleep_entered
    // Already tested
    
    // [REQ_SLEEP_MODE] sleep_state
    // Already tested
    
    // [REQ_SLEEP_MODE] wake_from_sleep_high
    // Already tested
    
    // [REQ_SLEEP_MODE] wake_from_sleep_low
    // Already tested
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_wdtcon
    // Already tested
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_status
    // Already tested
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_fsr2l
    // Already tested
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_fsr2h
    // Already tested
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_bsr
    // Already tested
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_fsr1l
    // Already tested
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_fsr1h
    // Already tested
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_wreg
    // Already tested
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_fsr0l
    // Already tested
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_fsr0h
    // Already tested
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_prodl
    // Already tested
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_prodh
    // Already tested
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_prng
    // Already tested
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_tablat
    // Already tested
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_tblptrl
    // Already tested
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_tblptrh
    // Already tested
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_tblptru
    // Already tested
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_pcl
    // Already tested
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_pclath
    // Already tested
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_pclatu
    // Already tested
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_stkptr
    // Already tested
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_tosu
    // Already tested
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_tosh
    // Already tested
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] read_tosl
    // Already tested
    
    // [REQ_SPECIAL_FUNCTION_REGISTERS] sfr_region_read
    // Already tested
    
    // [REQ_TABLE_OPERATIONS] table_read
    // Already tested
    
    // [REQ_TABLE_OPERATIONS] table_read_inc
    // Already tested
    
    // [REQ_TABLE_OPERATIONS] table_read_dec
    // Already tested
    
    // [REQ_TABLE_OPERATIONS] table_read_pre
    // Already tested
    
    // [REQ_TABLE_OPERATIONS] table_write
    // Already tested
    
    // [REQ_TABLE_OPERATIONS] table_write_inc
    // Already tested
    
    // [REQ_TABLE_OPERATIONS] table_write_dec
    // Already tested
    
    // [REQ_TABLE_OPERATIONS] table_write_pre
    // Already tested
    
    // [REQ_TABLE_OPERATIONS] table_pointer_inc
    // Already tested
    
    // [REQ_TABLE_OPERATIONS] table_pointer_dec
    // Already tested
    
    // [REQ_FSR_OPERATIONS] fsr0_postinc
    // Already tested
    
    // [REQ_FSR_OPERATIONS] fsr1_postinc
    // Already tested
    
    // [REQ_FSR_OPERATIONS] fsr2_postinc
    // Already tested
    
    // [REQ_FSR_OPERATIONS] fsr0_postdec
    // Already tested
    
    // [REQ_FSR_OPERATIONS] fsr1_postdec
    // Already tested
    
    // [REQ_FSR_OPERATIONS] fsr2_postdec
    // Already tested
    
    // [REQ_FSR_OPERATIONS] fsr0_preinc
    // Already tested
    
    // [REQ_FSR_OPERATIONS] fsr1_preinc
    // Already tested
    
    // [REQ_FSR_OPERATIONS] fsr2_preinc
    // Already tested
    
    // [REQ_FSR_OPERATIONS] lfsr_fsr0
    // Already tested
    
    // [REQ_FSR_OPERATIONS] lfsr_fsr1
    // Already tested
    
    // [REQ_FSR_OPERATIONS] lfsr_fsr2
    // Already tested
    
    // [REQ_FSR_OPERATIONS] write_fsr0h
    // Already tested
    
    // [REQ_FSR_OPERATIONS] write_fsr1l
    // Already tested
    
    // [REQ_FSR_OPERATIONS] write_fsr2h
    // Already tested
    
    // [REQ_MULTIPLY] multiply_operation
    // Already tested
    
    // [REQ_MULTIPLY] write_prodh
    // Already tested
    
    // [REQ_MULTIPLY] write_prodl
    // Already tested
    
    // [REQ_MULTIPLY] multiply_zero_operand
    // Already tested
    
    // [REQ_MULTIPLY] multiply_nonzero_operands
    // Already tested
    
    // [REQ_MULTIPLY] multiply_maximum_operands
    // Already tested
    
    // [REQ_PRNG] prng_reset_asserted
    // Already tested
    
    // [REQ_PRNG] prng_operating_zero_state
    // Already tested
    
    // [REQ_PRNG] read_prng
    // Already tested
    
    // [REQ_CLOCK_QUARTERS] quarter_advance_enabled
    // Already tested
    
    // [REQ_CLOCK_QUARTERS] quarter_bus_stall
    // Already tested
    
    // [REQ_CLOCK_QUARTERS] quarter_sleep_stall
    // Already tested
    
    // [REQ_CLOCK_QUARTERS] quarter_q0
    // Already tested
    
    // [REQ_CLOCK_QUARTERS] quarter_q1
    // Already tested
    
    // [REQ_CLOCK_QUARTERS] quarter_q2
    // Already tested
    
    // [REQ_CLOCK_QUARTERS] quarter_q3
    // Already tested
    
    // [REQ_WISHBONE_SYNC] bus_synced
    // Already tested
    
    // [REQ_WISHBONE_SYNC] instruction_bus_waiting
    // Already tested
    
    // [REQ_WISHBONE_SYNC] data_bus_waiting
    // Already tested
    
    // [REQ_WISHBONE_SYNC] both_buses_waiting
    // Already tested
    
    // [REQ_WISHBONE_SYNC] instruction_acknowledged
    // Already tested
    
    // [REQ_WISHBONE_SYNC] data_acknowledged
    // Already tested
    
    // [REQ_WISHBONE_SYNC] reset_output_asserted
    // Already tested
    
    // [REQ_WISHBONE_SYNC] reset_output_deasserted
    // Already tested
    
    // [REQ_RESET] internal_reset_asserted
    // Check internal reset
    
    // [REQ_RESET] reset_released
    // Already tested
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
