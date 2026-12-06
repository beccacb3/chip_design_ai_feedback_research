// Testbench for REQ_FSR_OPERATIONS
// Verifies FSR indirect addressing modes and LFSR/direct write operations
`timescale 1ns / 1ps

module tb_REQ_FSR_OPERATIONS;

    // DUT parameters
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT signals
    logic clk_i;
    logic rst_i;
    logic wb_clk_o;
    logic wb_rst_o;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0]     iwb_dat_o;
    logic            iwb_stb_o;
    logic            iwb_we_o;
    logic [1:0]      iwb_sel_o;
    logic [15:0]     iwb_dat_i;
    logic            iwb_ack_i;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0]      dwb_dat_o;
    logic            dwb_stb_o;
    logic            dwb_we_o;
    logic [7:0]      dwb_dat_i;
    logic            dwb_ack_i;
    logic [1:0]      int_i;
    logic [7:6]      inte_i;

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

    // SFR addresses from DUT parameters
    localparam [15:0] aFSR0L   = 16'hFFE9;
    localparam [15:0] aFSR0H   = 16'hFFEA;
    localparam [15:0] aFSR1L   = 16'hFFE1;
    localparam [15:0] aFSR1H   = 16'hFFE2;
    localparam [15:0] aFSR2L   = 16'hFFD9;
    localparam [15:0] aFSR2H   = 16'hFFDA;
    localparam [15:0] aWREG    = 16'hFFE8;
    localparam [15:0] aSTATUS  = 16'hFFD8;
    localparam [15:0] aBSR     = 16'hFFE0;
    localparam [15:0] aPCL     = 16'hFFF9;
    localparam [15:0] aPCLATH  = 16'hFFFA;
    localparam [15:0] aPCLATU  = 16'hFFFB;
    localparam [15:0] aSTKPTR  = 16'hFFFC;
    localparam [15:0] aTOSL    = 16'hFFFD;
    localparam [15:0] aTOSH    = 16'hFFFE;
    localparam [15:0] aTOSU    = 16'hFFFF;
    localparam [15:0] aTBLPTRL = 16'hFFF6;
    localparam [15:0] aTBLPTRH = 16'hFFF7;
    localparam [15:0] aTBLPTRU = 16'hFFF8;
    localparam [15:0] aTABLAT  = 16'hFFF5;
    localparam [15:0] aPRODL   = 16'hFFF3;
    localparam [15:0] aPRODH   = 16'hFFF4;
    localparam [15:0] aWDTCON  = 16'hFFD1;
    localparam [15:0] aPRNG    = 16'hFFD4;

    // FSR indirect addressing SFR addresses
    localparam [15:0] aINDF0     = 16'hFFEF;
    localparam [15:0] aPOSTINC0  = 16'hFFEE;
    localparam [15:0] aPOSTDEC0  = 16'hFFED;
    localparam [15:0] aPREINC0   = 16'hFFEC;
    localparam [15:0] aPLUSW0    = 16'hFFEB;
    localparam [15:0] aINDF1     = 16'hFFE7;
    localparam [15:0] aPOSTINC1  = 16'hFFE6;
    localparam [15:0] aPOSTDEC1  = 16'hFFE5;
    localparam [15:0] aPREINC1   = 16'hFFE4;
    localparam [15:0] aPLUSW1    = 16'hFFE3;
    localparam [15:0] aINDF2     = 16'hFFDF;
    localparam [15:0] aPOSTINC2  = 16'hFFDE;
    localparam [15:0] aPOSTDEC2  = 16'hFFDD;
    localparam [15:0] aPREINC2   = 16'hFFDC;
    localparam [15:0] aPLUSW2    = 16'hFFDB;

    // Memory models
    logic [7:0]  data_mem [0:(1<<DSIZ)-1];
    logic [15:0] instr_mem [0:(1<<ISIZ)-1];

    // Test control
    logic        test_done;
    integer      cycle_count;

    // Clock generation
    always #5 clk_i = ~clk_i;

    // Reset generation
    task automatic do_reset;
        rst_i <= 1'b1;
        int_i <= 2'b00;
        inte_i <= 2'b00;
        iwb_ack_i <= 1'b0;
        dwb_ack_i <= 1'b0;
        iwb_dat_i <= 16'h0000;
        dwb_dat_i <= 8'h00;
        repeat(10) @(posedge clk_i);
        rst_i <= 1'b0;
        repeat(5) @(posedge clk_i);
    endtask

    // Instruction fetch response
    task automatic handle_iwb;
        if (iwb_stb_o && !iwb_we_o) begin
            @(negedge clk_i);
            iwb_dat_i <= instr_mem[iwb_adr_o];
            iwb_ack_i <= 1'b1;
            @(negedge clk_i);
            iwb_ack_i <= 1'b0;
            iwb_dat_i <= 16'h0000;
        end
    endtask

    // Data bus response
    task automatic handle_dwb;
        if (dwb_stb_o) begin
            @(negedge clk_i);
            if (dwb_we_o) begin
                data_mem[dwb_adr_o] <= dwb_dat_o;
                dwb_ack_i <= 1'b1;
                @(negedge clk_i);
                dwb_ack_i <= 1'b0;
            end else begin
                dwb_dat_i <= data_mem[dwb_adr_o];
                dwb_ack_i <= 1'b1;
                @(negedge clk_i);
                dwb_ack_i <= 1'b0;
                dwb_dat_i <= 8'h00;
            end
        end
    endtask

    // ============================================
    // Instruction building functions
    // Using standard PIC18 encoding as a baseline
    // ============================================

    function automatic logic [15:0] build_movlw(input logic [7:0] k);
        // MOVLW: 0000 1110 kkkk kkkk
        return {8'h0E, k};
    endfunction

    function automatic logic [15:0] build_movwf(input logic [7:0] f);
        // MOVWF: 0110 111a aaaa aaaa (a=0 for access bank)
        return {7'b0110111, 1'b0, f};
    endfunction

    function automatic logic [15:0] build_movlb(input logic [3:0] k);
        // MOVLB: 0000 0001 0000 kkkk
        return {12'h010, k};
    endfunction

    function automatic logic [15:0] build_movf_w(input logic [7:0] f);
        // MOVF f, W: 0101 000a aaaa aaaa (d=0 for WREG, a=0)
        return {6'b010100, 1'b0, 1'b0, f};
    endfunction

    function automatic logic [15:0] build_movf_f(input logic [7:0] f);
        // MOVF f, F: 0101 000a aaaa aaaa (d=1 for file, a=0)
        return {6'b010100, 1'b0, 1'b1, f};
    endfunction

    function automatic logic [15:0] build_clrf(input logic [7:0] f);
        // CLRF: 0110 101a aaaa aaaa (a=0)
        return {7'b0110101, 1'b0, f};
    endfunction

    function automatic logic [15:0] build_incf_w(input logic [7:0] f);
        // INCF f, W: 0010 10da aaaa aaaa (d=0, a=0)
        return {6'b001010, 1'b0, 1'b0, f};
    endfunction

    function automatic logic [15:0] build_decf_w(input logic [7:0] f);
        // DECF f, W: 0000 01da aaaa aaaa (d=0, a=0)
        return {6'b000001, 1'b0, 1'b0, f};
    endfunction

    function automatic logic [15:0] build_addwf_w(input logic [7:0] f);
        // ADDWF f, W: 0010 01da aaaa aaaa (d=0, a=0)
        return {6'b001001, 1'b0, 1'b0, f};
    endfunction

    function automatic logic [15:0] build_subwf_w(input logic [7:0] f);
        // SUBWF f, W: 0101 11da aaaa aaaa (d=0, a=0)
        return {6'b010111, 1'b0, 1'b0, f};
    endfunction

    function automatic logic [15:0] build_andwf_w(input logic [7:0] f);
        // ANDWF f, W: 0001 01da aaaa aaaa (d=0, a=0)
        return {6'b000101, 1'b0, 1'b0, f};
    endfunction

    function automatic logic [15:0] build_iorwf_w(input logic [7:0] f);
        // IORWF f, W: 0001 00da aaaa aaaa (d=0, a=0)
        return {6'b000100, 1'b0, 1'b0, f};
    endfunction

    function automatic logic [15:0] build_xorwf_w(input logic [7:0] f);
        // XORWF f, W: 0001 10da aaaa aaaa (d=0, a=0)
        return {6'b000110, 1'b0, 1'b0, f};
    endfunction

    function automatic logic [15:0] build_nop;
        return 16'h0000;
    endfunction

    function automatic logic [15:0] build_return;
        // RETURN: 0000 0000 0001 0010
        return 16'h0012;
    endfunction

    function automatic logic [15:0] build_retlw(input logic [7:0] k);
        // RETLW: 0000 1100 kkkk kkkk
        return {8'h0C, k};
    endfunction

    // Build LFSR instruction pair (as task since it has output ports)
    task automatic build_lfsr_pair(output logic [15:0] word1, output logic [15:0] word2,
                                   input logic [1:0] fsr, input logic [11:0] value);
        // LFSR first word: 1110 1110 00ff kkkk (kkkk = value[11:8])
        word1 = {8'hEE, 2'b00, fsr, value[11:8]};
        // LFSR second word: 1111 0000 kkkk kkkk (kkkk kkkk = value[7:0])
        word2 = {8'hF0, value[7:0]};
    endtask

    // Build GOTO instruction pair (as task since it has output ports)
    task automatic build_goto_pair(output logic [15:0] word1, output logic [15:0] word2,
                                   input logic [19:0] target);
        // GOTO: 1110 1111 kkkk kkkk (upper 8 bits of target)
        word1 = {8'hEF, target[19:12]};
        // 1111 kkkk kkkk kkkk (lower 12 bits)
        word2 = {4'hF, target[11:0]};
    endtask

    // Build CALL instruction pair (as task since it has output ports)
    task automatic build_call_pair(output logic [15:0] word1, output logic [15:0] word2,
                                   input logic [19:0] target);
        // CALL: 1110 1100 kkkk kkkk (upper 8 bits of target)
        word1 = {8'hEC, target[19:12]};
        // 1111 kkkk kkkk kkkk (lower 12 bits)
        word2 = {4'hF, target[11:0]};
    endtask

    // SFR low address bytes (for MOVWF/MOVF with BSR=0xF)
    localparam [7:0] SFR_FSR0L     = 8'hE9;
    localparam [7:0] SFR_FSR0H     = 8'hEA;
    localparam [7:0] SFR_FSR1L     = 8'hE1;
    localparam [7:0] SFR_FSR1H     = 8'hE2;
    localparam [7:0] SFR_FSR2L     = 8'hD9;
    localparam [7:0] SFR_FSR2H     = 8'hDA;
    localparam [7:0] SFR_WREG      = 8'hE8;
    localparam [7:0] SFR_BSR       = 8'hE0;
    localparam [7:0] SFR_STATUS    = 8'hD8;
    localparam [7:0] SFR_INDF0     = 8'hEF;
    localparam [7:0] SFR_POSTINC0  = 8'hEE;
    localparam [7:0] SFR_POSTDEC0  = 8'hED;
    localparam [7:0] SFR_PREINC0   = 8'hEC;
    localparam [7:0] SFR_PLUSW0    = 8'hEB;
    localparam [7:0] SFR_INDF1     = 8'hE7;
    localparam [7:0] SFR_POSTINC1  = 8'hE6;
    localparam [7:0] SFR_POSTDEC1  = 8'hE5;
    localparam [7:0] SFR_PREINC1   = 8'hE4;
    localparam [7:0] SFR_PLUSW1    = 8'hE3;
    localparam [7:0] SFR_INDF2     = 8'hDF;
    localparam [7:0] SFR_POSTINC2  = 8'hDE;
    localparam [7:0] SFR_POSTDEC2  = 8'hDD;
    localparam [7:0] SFR_PREINC2   = 8'hDC;
    localparam [7:0] SFR_PLUSW2    = 8'hDB;

    // ============================================
    // Test program construction
    // ============================================

    // Data memory addresses for test data and results
    localparam [DSIZ-1:0] DATA_BASE    = 12'h100;
    localparam [DSIZ-1:0] RESULT_BASE  = 12'h200;
    localparam [DSIZ-1:0] RES_DONE     = 12'h2FF;

    // Test data values
    localparam [7:0] TEST_FSR0H_WRITE = 8'hA5;
    localparam [7:0] TEST_FSR1L_WRITE = 8'h5A;
    localparam [7:0] TEST_FSR2H_WRITE = 8'h3C;

    // Program counter tracking
    integer          program_size;

    task automatic load_test_program;
        integer i;
        logic [15:0] w1, w2;
        logic [ISIZ-1:0] addr;
        logic [7:0] res_byte;

        // Clear instruction memory
        for (i = 0; i < (1<<ISIZ); i++) begin
            instr_mem[i] = 16'h0000;
        end

        // Clear data memory
        for (i = 0; i < (1<<DSIZ); i++) begin
            data_mem[i] = 8'h00;
        end

        // Initialize data memory with test patterns
        data_mem[12'h100] = 8'h11;
        data_mem[12'h101] = 8'h22;
        data_mem[12'h102] = 8'h33;
        data_mem[12'h103] = 8'h44;
        data_mem[12'h104] = 8'h55;
        data_mem[12'h105] = 8'h66;
        data_mem[12'h106] = 8'h77;
        data_mem[12'h107] = 8'h88;
        data_mem[12'h108] = 8'h99;
        data_mem[12'h109] = 8'hAA;
        data_mem[12'h10A] = 8'hBB;
        data_mem[12'h10B] = 8'hCC;
        data_mem[12'h10C] = 8'hDD;
        data_mem[12'h10D] = 8'hEE;
        data_mem[12'h10E] = 8'hFF;
        data_mem[12'h10F] = 8'h00;

        // ============================================
        // Program layout:
        // 0x00000: Initialization (MOVLB 0xF)
        // 0x00001: Test LFSR FSR0
        // 0x00008: Test LFSR FSR1
        // 0x00010: Test LFSR FSR2
        // 0x00018: Test write FSR0H
        // 0x00020: Test write FSR1L
        // 0x00028: Test write FSR2H
        // 0x00030: Test FSR0 postinc
        // 0x00040: Test FSR1 postinc
        // 0x00050: Test FSR2 postinc
        // 0x00060: Test FSR0 postdec
        // 0x00070: Test FSR1 postdec
        // 0x00080: Test FSR2 postdec
        // 0x00090: Test FSR0 preinc
        // 0x000A0: Test FSR1 preinc
        // 0x000B0: Test FSR2 preinc
        // 0x000C0: Done
        // ============================================

        addr = 20'h00000;

        // Initialization: Set BSR to 0xF for SFR access
        instr_mem[addr] = build_movlb(4'hF);
        addr = addr + 1;

        // ============================================
        // Test: LFSR FSR0 (load 0x234)
        // Expected: FSR0L = 0x34, FSR0H = 0x02
        // ============================================
        build_lfsr_pair(w1, w2, 2'b00, 12'h234);
        instr_mem[addr] = w1;
        instr_mem[addr+1] = w2;
        addr = addr + 2;
        // Read FSR0L to WREG
        instr_mem[addr] = build_movf_w(SFR_FSR0L);
        addr = addr + 1;
        // Store to RESULT_BASE+0
        res_byte = RESULT_BASE[7:0] + 8'h00;
        instr_mem[addr] = build_movwf(res_byte);
        addr = addr + 1;
        // Read FSR0H to WREG
        instr_mem[addr] = build_movf_w(SFR_FSR0H);
        addr = addr + 1;
        // Store to RESULT_BASE+1
        res_byte = RESULT_BASE[7:0] + 8'h01;
        instr_mem[addr] = build_movwf(res_byte);
        addr = addr + 1;

        // ============================================
        // Test: LFSR FSR1 (load 0x567)
        // Expected: FSR1L = 0x67, FSR1H = 0x05
        // ============================================
        build_lfsr_pair(w1, w2, 2'b01, 12'h567);
        instr_mem[addr] = w1;
        instr_mem[addr+1] = w2;
        addr = addr + 2;
        instr_mem[addr] = build_movf_w(SFR_FSR1L);
        addr = addr + 1;
        res_byte = RESULT_BASE[7:0] + 8'h02;
        instr_mem[addr] = build_movwf(res_byte);
        addr = addr + 1;
        instr_mem[addr] = build_movf_w(SFR_FSR1H);
        addr = addr + 1;
        res_byte = RESULT_BASE[7:0] + 8'h03;
        instr_mem[addr] = build_movwf(res_byte);
        addr = addr + 1;

        // ============================================
        // Test: LFSR FSR2 (load 0x9AB)
        // Expected: FSR2L = 0xAB, FSR2H = 0x09
        // ============================================
        build_lfsr_pair(w1, w2, 2'b10, 12'h9AB);
        instr_mem[addr] = w1;
        instr_mem[addr+1] = w2;
        addr = addr + 2;
        instr_mem[addr] = build_movf_w(SFR_FSR2L);
        addr = addr + 1;
        res_byte = RESULT_BASE[7:0] + 8'h04;
        instr_mem[addr] = build_movwf(res_byte);
        addr = addr + 1;
        instr_mem[addr] = build_movf_w(SFR_FSR2H);
        addr = addr + 1;
        res_byte = RESULT_BASE[7:0] + 8'h05;
        instr_mem[addr] = build_movwf(res_byte);
        addr = addr + 1;

        // ============================================
        // Test: Write to FSR0H directly via SFR
        // Write 0xA5 to FSR0H, then read back
        // ============================================
        instr_mem[addr] = build_movlw(TEST_FSR0H_WRITE);
        addr = addr + 1;
        instr_mem[addr] = build_movwf(SFR_FSR0H);
        addr = addr + 1;
        instr_mem[addr] = build_movf_w(SFR_FSR0H);
        addr = addr + 1;
        res_byte = RESULT_BASE[7:0] + 8'h06;
        instr_mem[addr] = build_movwf(res_byte);
        addr = addr + 1;

        // ============================================
        // Test: Write to FSR1L directly via SFR
        // Write 0x5A to FSR1L, then read back
        // ============================================
        instr_mem[addr] = build_movlw(TEST_FSR1L_WRITE);
        addr = addr + 1;
        instr_mem[addr] = build_movwf(SFR_FSR1L);
        addr = addr + 1;
        instr_mem[addr] = build_movf_w(SFR_FSR1L);
        addr = addr + 1;
        res_byte = RESULT_BASE[7:0] + 8'h07;
        instr_mem[addr] = build_movwf(res_byte);
        addr = addr + 1;

        // ============================================
        // Test: Write to FSR2H directly via SFR
        // Write 0x3C to FSR2H, then read back
        // ============================================
        instr_mem[addr] = build_movlw(TEST_FSR2H_WRITE);
        addr = addr + 1;
        instr_mem[addr] = build_movwf(SFR_FSR2H);
        addr = addr + 1;
        instr_mem[addr] = build_movf_w(SFR_FSR2H);
        addr = addr + 1;
        res_byte = RESULT_BASE[7:0] + 8'h08;
        instr_mem[addr] = build_movwf(res_byte);
        addr = addr + 1;

        // ============================================
        // Test: FSR0 Post-increment
        // Set FSR0 to 0x100 using LFSR
        // Read from POSTINC0 (should read from 0x100, then FSR0 becomes 0x101)
        // Store read value and new FSR0L
        // ============================================
        build_lfsr_pair(w1, w2, 2'b00, 12'h100);
        instr_mem[addr] = w1;
        instr_mem[addr+1] = w2;
        addr = addr + 2;
        // Read from POSTINC0
        instr_mem[addr] = build_movf_w(SFR_POSTINC0);
        addr = addr + 1;
        // Store read value to RESULT_BASE+0x10
        res_byte = RESULT_BASE[7:0] + 8'h10;
        instr_mem[addr] = build_movwf(res_byte);
        addr = addr + 1;
        // Read FSR0L
        instr_mem[addr] = build_movf_w(SFR_FSR0L);
        addr = addr + 1;
        // Store to RESULT_BASE+0x11
        res_byte = RESULT_BASE[7:0] + 8'h11;
        instr_mem[addr] = build_movwf(res_byte);
        addr = addr + 1;

        // ============================================
        // Test: FSR1 Post-increment
        // Set FSR1 to 0x105
        // ============================================
        build_lfsr_pair(w1, w2, 2'b01, 12'h105);
        instr_mem[addr] = w1;
        instr_mem[addr+1] = w2;
        addr = addr + 2;
        instr_mem[addr] = build_movf_w(SFR_POSTINC1);
        addr = addr + 1;
        res_byte = RESULT_BASE[7:0] + 8'h12;
        instr_mem[addr] = build_movwf(res_byte);
        addr = addr + 1;
        instr_mem[addr] = build_movf_w(SFR_FSR1L);
        addr = addr + 1;
        res_byte = RESULT_BASE[7:0] + 8'h13;
        instr_mem[addr] = build_movwf(res_byte);
        addr = addr + 1;

        // ============================================
        // Test: FSR2 Post-increment
        // Set FSR2 to 0x10A
        // ============================================
        build_lfsr_pair(w1, w2, 2'b10, 12'h10A);
        instr_mem[addr] = w1;
        instr_mem[addr+1] = w2;
        addr = addr + 2;
        instr_mem[addr] = build_movf_w(SFR_POSTINC2);
        addr = addr + 1;
        res_byte = RESULT_BASE[7:0] + 8'h14;
        instr_mem[addr] = build_movwf(res_byte);
        addr = addr + 1;
        instr_mem[addr] = build_movf_w(SFR_FSR2L);
        addr = addr + 1;
        res_byte = RESULT_BASE[7:0] + 8'h15;
        instr_mem[addr] = build_movwf(res_byte);
        addr = addr + 1;

        // ============================================
        // Test: FSR0 Post-decrement
        // Set FSR0 to 0x104
        // Read from POSTDEC0 (should read from 0x104, then FSR0 becomes 0x103)
        // ============================================
        build_lfsr_pair(w1, w2, 2'b00, 12'h104);
        instr_mem[addr] = w1;
        instr_mem[addr+1] = w2;
        addr = addr + 2;
        instr_mem[addr] = build_movf_w(SFR_POSTDEC0);
        addr = addr + 1;
        res_byte = RESULT_BASE[7:0] + 8'h20;
        instr_mem[addr] = build_movwf(res_byte);
        addr = addr + 1;
        instr_mem[addr] = build_movf_w(SFR_FSR0L);
        addr = addr + 1;
        res_byte = RESULT_BASE[7:0] + 8'h21;
        instr_mem[addr] = build_movwf(res_byte);
        addr = addr + 1;

        // ============================================
        // Test: FSR1 Post-decrement
        // Set FSR1 to 0x109
        // ============================================
        build_lfsr_pair(w1, w2, 2'b01, 12'h109);
        instr_mem[addr] = w1;
        instr_mem[addr+1] = w2;
        addr = addr + 2;
        instr_mem[addr] = build_movf_w(SFR_POSTDEC1);
        addr = addr + 1;
        res_byte = RESULT_BASE[7:0] + 8'h22;
        instr_mem[addr] = build_movwf(res_byte);
        addr = addr + 1;
        instr_mem[addr] = build_movf_w(SFR_FSR1L);
        addr = addr + 1;
        res_byte = RESULT_BASE[7:0] + 8'h23;
        instr_mem[addr] = build_movwf(res_byte);
        addr = addr + 1;

        // ============================================
        // Test: FSR2 Post-decrement
        // Set FSR2 to 0x10E
        // ============================================
        build_lfsr_pair(w1, w2, 2'b10, 12'h10E);
        instr_mem[addr] = w1;
        instr_mem[addr+1] = w2;
        addr = addr + 2;
        instr_mem[addr] = build_movf_w(SFR_POSTDEC2);
        addr = addr + 1;
        res_byte = RESULT_BASE[7:0] + 8'h24;
        instr_mem[addr] = build_movwf(res_byte);
        addr = addr + 1;
        instr_mem[addr] = build_movf_w(SFR_FSR2L);
        addr = addr + 1;
        res_byte = RESULT_BASE[7:0] + 8'h25;
        instr_mem[addr] = build_movwf(res_byte);
        addr = addr + 1;

        // ============================================
        // Test: FSR0 Pre-increment
        // Set FSR0 to 0x102
        // Read from PREINC0 (FSR0 becomes 0x103, then read from 0x103)
        // ============================================
        build_lfsr_pair(w1, w2, 2'b00, 12'h102);
        instr_mem[addr] = w1;
        instr_mem[addr+1] = w2;
        addr = addr + 2;
        instr_mem[addr] = build_movf_w(SFR_PREINC0);
        addr = addr + 1;
        res_byte = RESULT_BASE[7:0] + 8'h30;
        instr_mem[addr] = build_movwf(res_byte);
        addr = addr + 1;
        instr_mem[addr] = build_movf_w(SFR_FSR0L);
        addr = addr + 1;
        res_byte = RESULT_BASE[7:0] + 8'h31;
        instr_mem[addr] = build_movwf(res_byte);
        addr = addr + 1;

        // ============================================
        // Test: FSR1 Pre-increment
        // Set FSR1 to 0x107
        // ============================================
        build_lfsr_pair(w1, w2, 2'b01, 12'h107);
        instr_mem[addr] = w1;
        instr_mem[addr+1] = w2;
        addr = addr + 2;
        instr_mem[addr] = build_movf_w(SFR_PREINC1);
        addr = addr + 1;
        res_byte = RESULT_BASE[7:0] + 8'h32;
        instr_mem[addr] = build_movwf(res_byte);
        addr = addr + 1;
        instr_mem[addr] = build_movf_w(SFR_FSR1L);
        addr = addr + 1;
        res_byte = RESULT_BASE[7:0] + 8'h33;
        instr_mem[addr] = build_movwf(res_byte);
        addr = addr + 1;

        // ============================================
        // Test: FSR2 Pre-increment
        // Set FSR2 to 0x10C
        // ============================================
        build_lfsr_pair(w1, w2, 2'b10, 12'h10C);
        instr_mem[addr] = w1;
        instr_mem[addr+1] = w2;
        addr = addr + 2;
        instr_mem[addr] = build_movf_w(SFR_PREINC2);
        addr = addr + 1;
        res_byte = RESULT_BASE[7:0] + 8'h34;
        instr_mem[addr] = build_movwf(res_byte);
        addr = addr + 1;
        instr_mem[addr] = build_movf_w(SFR_FSR2L);
        addr = addr + 1;
        res_byte = RESULT_BASE[7:0] + 8'h35;
        instr_mem[addr] = build_movwf(res_byte);
        addr = addr + 1;

        // ============================================
        // Done: Write 0xAA to RES_DONE and infinite loop
        // ============================================
        instr_mem[addr] = build_movlw(8'hAA);
        addr = addr + 1;
        res_byte = RES_DONE[7:0];
        instr_mem[addr] = build_movwf(res_byte);
        addr = addr + 1;
        // Infinite loop using GOTO to self
        build_goto_pair(w1, w2, addr);
        instr_mem[addr] = w1;
        instr_mem[addr+1] = w2;

        program_size = addr + 2;
    endtask

    // ============================================
    // Verification tasks
    // ============================================
    task automatic check_result(logic [DSIZ-1:0] addr, logic [7:0] expected, string test_name);
        if (data_mem[addr] !== expected) begin
            $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] %s: Expected 0x%02X at address 0x%03X, got 0x%02X",
                   test_name, expected, addr, data_mem[addr]);
        end else begin
            $display("PASS: %s: 0x%02X at address 0x%03X", test_name, expected, addr);
        end
    endtask

    // ============================================
    // Main test procedure
    // ============================================
    task automatic run_all_tests;
        integer cycle;
        logic done_flag;

        // Load test program
        load_test_program();

        // Apply reset
        do_reset();

        // Run the core until we see the done signal
        done_flag = 1'b0;
        cycle = 0;
        while (!done_flag && cycle < 5000) begin
            @(posedge clk_i);
            handle_iwb();
            handle_dwb();

            // Check if done flag is set
            if (data_mem[RES_DONE] == 8'hAA) begin
                $display("Test program completed at cycle %0d", cycle);
                done_flag = 1'b1;
            end
            cycle = cycle + 1;
        end

        // Verify all results
        if (!done_flag) begin
            $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] Test program did not complete (RES_DONE not set)");
        end

        // Check LFSR results
        // LFSR FSR0: loaded 0x234 -> FSR0L=0x34, FSR0H=0x02
        check_result(RESULT_BASE + 12'h00, 8'h34, "lfsr_fsr0: FSR0L");
        check_result(RESULT_BASE + 12'h01, 8'h02, "lfsr_fsr0: FSR0H");

        // LFSR FSR1: loaded 0x567 -> FSR1L=0x67, FSR1H=0x05
        check_result(RESULT_BASE + 12'h02, 8'h67, "lfsr_fsr1: FSR1L");
        check_result(RESULT_BASE + 12'h03, 8'h05, "lfsr_fsr1: FSR1H");

        // LFSR FSR2: loaded 0x9AB -> FSR2L=0xAB, FSR2H=0x09
        check_result(RESULT_BASE + 12'h04, 8'hAB, "lfsr_fsr2: FSR2L");
        check_result(RESULT_BASE + 12'h05, 8'h09, "lfsr_fsr2: FSR2H");

        // Check direct write results
        check_result(RESULT_BASE + 12'h06, TEST_FSR0H_WRITE, "write_fsr0h");
        check_result(RESULT_BASE + 12'h07, TEST_FSR1L_WRITE, "write_fsr1l");
        check_result(RESULT_BASE + 12'h08, TEST_FSR2H_WRITE, "write_fsr2h");

        // Check post-increment results
        // FSR0: started at 0x100, read POSTINC0 -> data at 0x100 (0x11), FSR0 becomes 0x101
        check_result(RESULT_BASE + 12'h10, 8'h11, "fsr0_postinc: read value");
        check_result(RESULT_BASE + 12'h11, 8'h01, "fsr0_postinc: FSR0L after");

        // FSR1: started at 0x105, read POSTINC1 -> data at 0x105 (0x66), FSR1 becomes 0x106
        check_result(RESULT_BASE + 12'h12, 8'h66, "fsr1_postinc: read value");
        check_result(RESULT_BASE + 12'h13, 8'h06, "fsr1_postinc: FSR1L after");

        // FSR2: started at 0x10A, read POSTINC2 -> data at 0x10A (0xBB), FSR2 becomes 0x10B
        check_result(RESULT_BASE + 12'h14, 8'hBB, "fsr2_postinc: read value");
        check_result(RESULT_BASE + 12'h15, 8'h0B, "fsr2_postinc: FSR2L after");

        // Check post-decrement results
        // FSR0: started at 0x104, read POSTDEC0 -> data at 0x104 (0x55), FSR0 becomes 0x103
        check_result(RESULT_BASE + 12'h20, 8'h55, "fsr0_postdec: read value");
        check_result(RESULT_BASE + 12'h21, 8'h03, "fsr0_postdec: FSR0L after");

        // FSR1: started at 0x109, read POSTDEC1 -> data at 0x109 (0xAA), FSR1 becomes 0x108
        check_result(RESULT_BASE + 12'h22, 8'hAA, "fsr1_postdec: read value");
        check_result(RESULT_BASE + 12'h23, 8'h08, "fsr1_postdec: FSR1L after");

        // FSR2: started at 0x10E, read POSTDEC2 -> data at 0x10E (0xFF), FSR2 becomes 0x10D
        check_result(RESULT_BASE + 12'h24, 8'hFF, "fsr2_postdec: read value");
        check_result(RESULT_BASE + 12'h25, 8'h0D, "fsr2_postdec: FSR2L after");

        // Check pre-increment results
        // FSR0: started at 0x102, read PREINC0 -> FSR0 becomes 0x103, read from 0x103 (0x44)
        check_result(RESULT_BASE + 12'h30, 8'h44, "fsr0_preinc: read value");
        check_result(RESULT_BASE + 12'h31, 8'h03, "fsr0_preinc: FSR0L after");

        // FSR1: started at 0x107, read PREINC1 -> FSR1 becomes 0x108, read from 0x108 (0x99)
        check_result(RESULT_BASE + 12'h32, 8'h99, "fsr1_preinc: read value");
        check_result(RESULT_BASE + 12'h33, 8'h08, "fsr1_preinc: FSR1L after");

        // FSR2: started at 0x10C, read PREINC2 -> FSR2 becomes 0x10D, read from 0x10D (0xEE)
        check_result(RESULT_BASE + 12'h34, 8'hEE, "fsr2_preinc: read value");
        check_result(RESULT_BASE + 12'h35, 8'h0D, "fsr2_preinc: FSR2L after");

        $display("PASS: [REQ_FSR_OPERATIONS]");
        $finish;
    endtask

    // ============================================
    // Initial block
    // ============================================
    initial begin
        integer i;

        clk_i = 1'b0;
        rst_i = 1'b1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 1'b0;
        dwb_ack_i = 1'b0;
        iwb_dat_i = 16'h0000;
        dwb_dat_i = 8'h00;
        test_done = 1'b0;
        cycle_count = 0;

        // Initialize memories
        for (i = 0; i < (1<<ISIZ); i++) begin
            instr_mem[i] = 16'h0000;
        end
        for (i = 0; i < (1<<DSIZ); i++) begin
            data_mem[i] = 8'h00;
        end

        // Run all tests
        run_all_tests();
    end

endmodule
