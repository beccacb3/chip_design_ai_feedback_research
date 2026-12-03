`timescale 1ns/1ps

module ae18_core_tb;

    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 8;

    reg             clk_i;
    reg             rst_i;
    reg  [1:0]      int_i;
    reg  [7:6]      inte_i;

    wire            wb_clk_o;
    wire            wb_rst_o;
    wire [ISIZ-1:0] iwb_adr_o;
    wire [15:0]     iwb_dat_o;
    wire            iwb_stb_o;
    wire            iwb_we_o;
    wire [1:0]      iwb_sel_o;
    reg  [15:0]     iwb_dat_i;
    reg             iwb_ack_i;

    wire [DSIZ-1:0] dwb_adr_o;
    wire [7:0]      dwb_dat_o;
    wire            dwb_stb_o;
    wire            dwb_we_o;
    reg  [7:0]      dwb_dat_i;
    reg             dwb_ack_i;

    // Program ROM (1024 words = 2KB) and Data RAM (4096 bytes).
    reg [15:0] rom [0:1023];
    reg [7:0]  ram [0:4095];

    // Optional Wishbone wait-state injection control.
    reg        inject_iwb_wait;
    reg        inject_dwb_wait;
    reg        iwb_wait_done;
    reg        dwb_wait_done;

    // Track key RAM writes & WDT reset events.
    reg        saw_main_done;
    reg        saw_high_isr;
    reg        saw_low_isr;
    reg        saw_pre_sleep1;
    reg        saw_pre_sleep2;
    reg        saw_sleep_wake1;
    reg        saw_sleep_wake2;
    reg        saw_table_write;
    integer    checks = 0;

    ae18_core #(
        .ISIZ (ISIZ),
        .DSIZ (DSIZ),
        .WSIZ (WSIZ)
    ) dut (
        .wb_clk_o  (wb_clk_o),
        .wb_rst_o  (wb_rst_o),
        .iwb_adr_o (iwb_adr_o),
        .iwb_dat_o (iwb_dat_o),
        .iwb_stb_o (iwb_stb_o),
        .iwb_we_o  (iwb_we_o),
        .iwb_sel_o (iwb_sel_o),
        .dwb_adr_o (dwb_adr_o),
        .dwb_dat_o (dwb_dat_o),
        .dwb_stb_o (dwb_stb_o),
        .dwb_we_o  (dwb_we_o),
        .iwb_dat_i (iwb_dat_i),
        .iwb_ack_i (iwb_ack_i),
        .dwb_dat_i (dwb_dat_i),
        .dwb_ack_i (dwb_ack_i),
        .int_i     (int_i),
        .inte_i    (inte_i),
        .clk_i     (clk_i),
        .rst_i     (rst_i)
    );

    initial clk_i = 1'b0;
    always #2 clk_i = ~clk_i;

    // Combinational Wishbone slaves with optional single-cycle wait-state injection.
    always @(*) begin
        iwb_dat_i = rom[iwb_adr_o[10:1]];
        dwb_dat_i = ram[dwb_adr_o];
        iwb_ack_i = iwb_stb_o && !(inject_iwb_wait && !iwb_wait_done);
        dwb_ack_i = dwb_stb_o && !(inject_dwb_wait && !dwb_wait_done);
    end

    always @(posedge clk_i) begin
        if (!rst_i) begin
            iwb_wait_done <= 1'b0;
            dwb_wait_done <= 1'b0;
        end else begin
            if (inject_iwb_wait && iwb_stb_o && !iwb_wait_done)
                iwb_wait_done <= 1'b1;
            else if (!iwb_stb_o)
                iwb_wait_done <= 1'b0;

            if (inject_dwb_wait && dwb_stb_o && !dwb_wait_done)
                dwb_wait_done <= 1'b1;
            else if (!dwb_stb_o)
                dwb_wait_done <= 1'b0;

            // Handle instruction-memory table writes.
            if (iwb_stb_o && iwb_ack_i && iwb_we_o) begin
                if (iwb_sel_o[0])
                    rom[iwb_adr_o[10:1]][7:0]  <= iwb_dat_o[7:0];
                if (iwb_sel_o[1])
                    rom[iwb_adr_o[10:1]][15:8] <= iwb_dat_o[15:8];
                saw_table_write <= 1'b1;
            end

            // Handle data RAM writes and monitor test checkpoints.
            if (dwb_stb_o && dwb_ack_i && dwb_we_o) begin
                ram[dwb_adr_o] <= dwb_dat_o;
                if (dwb_adr_o == 12'h070 && dwb_dat_o == 8'hA1)
                    saw_high_isr <= 1'b1;
                if (dwb_adr_o == 12'h071 && dwb_dat_o == 8'hB2)
                    saw_low_isr <= 1'b1;
                if (dwb_adr_o == 12'h072 && dwb_dat_o == 8'hC3)
                    saw_sleep_wake1 <= 1'b1;
                if (dwb_adr_o == 12'h073 && dwb_dat_o == 8'hD4)
                    saw_sleep_wake2 <= 1'b1;
                if (dwb_adr_o == 12'h074 && dwb_dat_o == 8'h11)
                    saw_pre_sleep1 <= 1'b1;
                if (dwb_adr_o == 12'h075 && dwb_dat_o == 8'h22)
                    saw_pre_sleep2 <= 1'b1;
                if (dwb_adr_o == 12'h07F && dwb_dat_o == 8'h5A)
                    saw_main_done <= 1'b1;
            end
        end
    end

    integer pc;
    task emit;
        input [15:0] insn;
        begin
            rom[pc] = insn;
            pc = pc + 1;
        end
    endtask

    integer idx, cyc, wdt_reset_seen;

    initial begin
        for (idx = 0; idx < 1024; idx = idx + 1)
            rom[idx] = 16'h0000; // NOP
        for (idx = 0; idx < 4096; idx = idx + 1)
            ram[idx] = 8'h00;

        // Seed table data at word address 0x0200 (byte addr 0x0400).
        rom[10'h200] = 16'hCAFE;
        rom[10'h201] = 16'hBEEF;

        // ---- Reset vector (word 0x0000) -> GOTO 0x0020 ----
        rom[10'h000] = 16'hEF20; // GOTO low8 = 0x20
        rom[10'h001] = 16'hF000; // GOTO high12 = 0x000

        // ---- High ISR vector (word 0x0004, byte 0x0008) ----
        rom[10'h004] = 16'h0EA1; // MOVLW 0xA1
        rom[10'h005] = 16'h6E70; // MOVWF 0x70, 0
        rom[10'h006] = 16'h0011; // RETFIE 1 (fast shadow restore -> status_restore)

        // ---- Low ISR vector (word 0x000C, byte 0x0018) ----
        rom[10'h00C] = 16'h0EB2; // MOVLW 0xB2
        rom[10'h00D] = 16'h6E71; // MOVWF 0x71, 0
        rom[10'h00E] = 16'h0010; // RETFIE 0

        // ---- Subroutine at word 0x0180 (called via CALL s=1 & RCALL) ----
        rom[10'h180] = 16'h0E33; // MOVLW 0x33
        rom[10'h181] = 16'h0013; // RETURN 1 (shadow restore)

        // ---- Subroutine at word 0x0188 (returns via RETLW) ----
        rom[10'h188] = 16'h0C77; // RETLW 0x77

        // ---- Main test program starting at word 0x0020 ----
        pc = 10'h020;

        // 0. Disable WDT first (write 0 to WDTCON = 0xFFD1) + CLRWDT.
        emit(16'h0004); // CLRWDT
        emit(16'h0E00); // MOVLW 0x00
        emit(16'h6ED1); // MOVWF aWDTCON (0xD1, a=0) -> wdt_write_enable, wdt_disabled

        // 1. Basic ALU arithmetic & boundary cases + status flags (N, OV, Z, DC, C).
        // 1a. ADD zero + zero (Z=1, C=0, N=0, OV=0, DC=0)
        emit(16'h0E00); // MOVLW 0x00
        emit(16'h0F00); // ADDLW 0x00 -> W=0x00, Z=1, C=0, N=0, OV=0, DC=0
        emit(16'h6E10); // MOVWF 0x10 -> ram[0x10] = 0x00

        // 1b. ADD 0x7F + 0x7F -> 0xFE (OV=1, N=1, DC=1, C=0, Z=0)
        emit(16'h0E7F); // MOVLW 0x7F
        emit(16'h0F7F); // ADDLW 0x7F -> W=0xFE, OV=1, N=1, DC=1
        emit(16'h6E11); // MOVWF 0x11 -> ram[0x11] = 0xFE

        // 1c. ADD 0xFF + 0xFF -> 0xFE (add_maximum_operands, C=1)
        emit(16'h0EFF); // MOVLW 0xFF
        emit(16'h0FFF); // ADDLW 0xFF -> W=0xFE, C=1
        emit(16'h6E12); // MOVWF 0x12 -> ram[0x12] = 0xFE

        // 1d. ADDC (ADDWFC): 0x10 + 0x05 + C(1) = 0x16
        emit(16'h0E05); // MOVLW 0x05
        emit(16'h6E20); // MOVWF 0x20
        emit(16'h0E10); // MOVLW 0x10
        emit(16'h2020); // ADDWFC 0x20, 0, 0 -> W = 0x16
        emit(16'h6E13); // MOVWF 0x13
        // Also execute decode_alu_add opcode pattern (0x21xx = ADDWFC f,0,1)
        emit(16'h0100); // MOVLB 0x00 (bank 0)
        emit(16'h2120); // ADDWFC 0x20, 0, 1 (rROMLAT[15:8] == 0x21 -> decode_alu_add, MXBSR_BSR!)

        // 1e. SUB equal operands (0x22 - 0x22 = 0, Z=1, C=1) and smaller target (0x10 - 0x30)
        emit(16'h0E22); // MOVLW 0x22
        emit(16'h0822); // SUBLW 0x22 -> subtract_equal_operands
        emit(16'h6E14); // MOVWF 0x14 -> 0x00
        emit(16'h0E30); // MOVLW 0x30
        emit(16'h0810); // SUBLW 0x10 -> 0x10 - 0x30 = 0xE0 (subtract_smaller_target, C=0)
        emit(16'h6E15); // MOVWF 0x15 -> 0xE0
        // Also execute SUBWF, SUBWFB, NEGF, and decode_alu_sub pattern (0x53xx = MOVF f,1,1)
        emit(16'h0E05); // MOVLW 0x05
        emit(16'h5C20); // SUBWF 0x20, 0, 0
        emit(16'h5820); // SUBWFB 0x20, 0, 0 (alu_subc)
        emit(16'h5320); // MOVF 0x20, 1, 1 (rROMLAT[15:8] == 0x53 -> decode_alu_sub)
        emit(16'h6C20); // NEGF 0x20, 0 (alu_neg)

        // 1f. Logical ops (AND, IOR, XOR), rotates (RRC, RLC, RRNC, RLNC), SWAP, CLRF, DAW.
        emit(16'h0EF0); // MOVLW 0xF0
        emit(16'h6E21); // MOVWF 0x21
        emit(16'h0E0F); // MOVLW 0x0F
        emit(16'h1021); // IORWF 0x21, 0, 0 (alu_ior)
        emit(16'h1121); // IORWF 0x21, 0, 1 (rROMLAT[15:8]==0x11 -> decode_alu_and)
        emit(16'h1221); // IORWF 0x21, 1, 0 (rROMLAT[15:8]==0x12 -> decode_alu_xor)
        emit(16'h1421); // ANDWF 0x21, 0, 0 (alu_and)
        emit(16'h1821); // XORWF 0x21, 0, 0 (alu_xor)
        emit(16'h3021); // RRCF 0x21, 0, 0 (alu_rrc, status_czn)
        emit(16'h3421); // RLCF 0x21, 0, 0 (alu_rlc)
        emit(16'h3821); // SWAPF 0x21, 0, 0 (alu_swap)
        emit(16'h4021); // RRNCF 0x21, 0, 0 (alu_rrnc, status_zn)
        emit(16'h4421); // RLNCF 0x21, 0, 0 (alu_rlnc)
        emit(16'h6A22); // CLRF 0x22, 0 (status_z)
        emit(16'h0007); // DAW (status_c)

        // 1g. Bit-mask ops (BSF -> MXSRC_MASK, BCF -> MXTGT_MASK) + MOVFF (MXBSR_LIT).
        emit(16'h8022); // BSF 0x22, 0, 0
        emit(16'h9022); // BCF 0x22, 0, 0
        emit(16'hC011); // MOVFF 0x011 -> 0x023 (word 1)
        emit(16'hF023); // MOVFF dst 0x023 (word 2)

        // 2. Multiply operations: zero, nonzero, and max (0xFF * 0xFF = 0xFE01) + direct PRODH/PRODL writes.
        emit(16'h0E00); // MOVLW 0x00
        emit(16'h0D05); // MULLW 0x05 -> 0x0000 (multiply_zero_operand)
        emit(16'h0E07); // MOVLW 0x07
        emit(16'h0D09); // MULLW 0x09 -> 0x003F (multiply_nonzero_operands)
        emit(16'h50F3); // MOVF aPRODL, 0, 0
        emit(16'h6E16); // MOVWF 0x16 -> ram[0x16] = 0x3F
        emit(16'h0EFF); // MOVLW 0xFF
        emit(16'h0DFF); // MULLW 0xFF -> 0xFE01 (multiply_maximum_operands)
        emit(16'h50F4); // MOVF aPRODH, 0, 0
        emit(16'h6E17); // MOVWF 0x17 -> ram[0x17] = 0xFE
        emit(16'h50F3); // MOVF aPRODL, 0, 0
        emit(16'h6E18); // MOVWF 0x18 -> ram[0x18] = 0x01
        emit(16'h0E12); // MOVLW 0x12
        emit(16'h6EF4); // MOVWF aPRODH (write_prodh)
        emit(16'h0E34); // MOVLW 0x34
        emit(16'h6EF3); // MOVWF aPRODL (write_prodl)

        // 3. All 8 conditional branches (both TRUE and FALSE!) via direct STATUS writes (status_write).
        // First set STATUS = 5'b11111 (N=1, OV=1, Z=1, DC=1, C=1).
        emit(16'h0E1F); // MOVLW 0x1F
        emit(16'h6ED8); // MOVWF aSTATUS (status_write)
        emit(16'hE000); // BZ  +0 (TRUE, decode_branch)
        emit(16'hE100); // BNZ +0 (FALSE)
        emit(16'hE200); // BC  +0 (TRUE)
        emit(16'hE300); // BNC +0 (FALSE)
        emit(16'hE400); // BOV +0 (TRUE)
        emit(16'hE500); // BNOV+0 (FALSE)
        emit(16'hE600); // BN  +0 (TRUE, decode_call pattern 0xE6xx!)
        emit(16'hE700); // BNN +0 (FALSE)
        // Now clear STATUS = 5'b00000 (N=0, OV=0, Z=0, DC=0, C=0).
        emit(16'h0E00); // MOVLW 0x00
        emit(16'h6ED8); // MOVWF aSTATUS
        emit(16'hE000); // BZ  +0 (FALSE)
        emit(16'hE100); // BNZ +0 (TRUE)
        emit(16'hE200); // BC  +0 (FALSE)
        emit(16'hE300); // BNC +0 (TRUE)
        emit(16'hE400); // BOV +0 (FALSE)
        emit(16'hE500); // BNOV+0 (TRUE)
        emit(16'hE600); // BN  +0 (FALSE)
        emit(16'hE700); // BNN +0 (TRUE)

        // 4. Skip instructions (SZ, SNZ, SNC, SU).
        emit(16'h0E01); // MOVLW 0x01
        emit(16'h6E25); // MOVWF 0x25
        emit(16'h2E25); // DECFSZ 0x25, 1, 0 -> becomes 0, skips next NOP (skip_if_zero)
        emit(16'h0000); // skipped NOP
        emit(16'h4A25); // INFSNZ 0x25, 1, 0 -> becomes 1, skips next NOP (skip_if_not_zero)
        emit(16'h0000); // skipped NOP
        emit(16'h0E05); // MOVLW 0x05
        emit(16'h6025); // CPFSLT 0x25, 0 -> 1 < 5 skips next NOP (skip_if_not_carry)
        emit(16'h0000); // skipped NOP
        emit(16'hD001); // BRA +1 (skip_unconditional, pc_near_branch)
        emit(16'h0000); // skipped NOP

        // 5. Stack operations: CALL (fast=1 -> interrupt_call_save), RETURN (fast=1),
        //    CALL RETLW, PUSH, POP, STKPTR/TOS writes, stack overflow & underflow!
        emit(16'hED80); // CALL 0x0180, s=1 (word 1: 0xEC00 | 0x0100 | 0x80)
        emit(16'hF001); // CALL high12 = 0x001 (word 2)
        emit(16'hEC88); // CALL 0x0188, s=0 (word 1)
        emit(16'hF001); // CALL high12 = 0x001 (word 2) -> returns W=0x77 via RETLW
        emit(16'h6E19); // MOVWF 0x19 -> ram[0x19] = 0x77
        emit(16'h0005); // PUSH (stack_push)
        emit(16'h0006); // POP  (stack_pop)
        emit(16'h0006); // POP at STKPTR=0 -> stack_underflow (wSTKDEC == 6'h3F)
        emit(16'h0E1F); // MOVLW 0x1F
        emit(16'h6EFC); // MOVWF aSTKPTR (stack_write_stkptr -> wSTKINC == 6'h20 -> stack_overflow!)
        emit(16'h0005); // PUSH at STKPTR=0x1F (saturated)
        emit(16'h0E00); // MOVLW 0x00
        emit(16'h6EFC); // MOVWF aSTKPTR -> restore 0
        emit(16'h0E44); // MOVLW 0x44
        emit(16'h6EFD); // MOVWF aTOSL (stack_write_tos)
        emit(16'h6EFE); // MOVWF aTOSH
        emit(16'h6EFF); // MOVWF aTOSU

        // 6. LFSR + all FSR0/1/2 indirect, preinc, postinc, postdec + direct SFR writes.
        emit(16'hEE00); // LFSR 0, 0x040 (word 1: f=0, hi=0)
        emit(16'hF040); // (word 2: lo=0x40)
        emit(16'hEE10); // LFSR 1, 0x044 (word 1: f=1, hi=0)
        emit(16'hF044); // (word 2: lo=0x44)
        emit(16'hEE20); // LFSR 2, 0x048 (word 1: f=2, hi=0)
        emit(16'hF048); // (word 2: lo=0x48)
        emit(16'h0EA0); // MOVLW 0xA0
        emit(16'h6EEF); // MOVWF aINDF0    (indirect_fsr0)
        emit(16'h6EEE); // MOVWF aPOSTINC0 (fsr0_postinc)
        emit(16'h6EED); // MOVWF aPOSTDEC0 (fsr0_postdec)
        emit(16'h6EEC); // MOVWF aPREINC0  (fsr0_preinc)
        emit(16'h6EE7); // MOVWF aINDF1    (indirect_fsr1)
        emit(16'h6EE6); // MOVWF aPOSTINC1 (fsr1_postinc)
        emit(16'h6EE5); // MOVWF aPOSTDEC1 (fsr1_postdec)
        emit(16'h6EE4); // MOVWF aPREINC1  (fsr1_preinc)
        emit(16'h6EDF); // MOVWF aINDF2    (indirect_fsr2)
        emit(16'h6EDE); // MOVWF aPOSTINC2 (fsr2_postinc)
        emit(16'h6EDD); // MOVWF aPOSTDEC2 (fsr2_postdec)
        emit(16'h6EDC); // MOVWF aPREINC2  (fsr2_preinc)
        // Direct SFR writes to FSR0H, FSR1L, FSR2H.
        emit(16'h0E00); // MOVLW 0x00
        emit(16'h6EEA); // MOVWF aFSR0H (write_fsr0h)
        emit(16'h6EE1); // MOVWF aFSR1L (write_fsr1l)
        emit(16'h6EDA); // MOVWF aFSR2H (write_fsr2h)

        // 7. Table read and write operations (all 8 variants: RD, RD+, RD-, +RD, WT, WT+, WT-, +WT).
        emit(16'h0E00); // MOVLW 0x00
        emit(16'h6EF8); // MOVWF aTBLPTRU
        emit(16'h0E04); // MOVLW 0x04
        emit(16'h6EF7); // MOVWF aTBLPTRH
        emit(16'h0E00); // MOVLW 0x00
        emit(16'h6EF6); // MOVWF aTBLPTRL (byte addr 0x000400 -> rom[0x200])
        emit(16'h0008); // TBLRD*   (decode_table_op, table_read)
        emit(16'h0009); // TBLRD*+  (table_read_inc, table_pointer_inc)
        emit(16'h000A); // TBLRD*-  (table_read_dec, table_pointer_dec)
        emit(16'h000B); // TBLRD+*  (table_read_pre)
        emit(16'h0E55); // MOVLW 0x55
        emit(16'h6EF5); // MOVWF aTABLAT
        emit(16'h000C); // TBLWT*   (table_write)
        emit(16'h000D); // TBLWT*+  (table_write_inc)
        emit(16'h000E); // TBLWT*-  (table_write_dec)
        emit(16'h000F); // TBLWT+*  (table_write_pre)

        // 8. Read ALL 24 Special Function Registers (MOVF sfr, 0, 0).
        emit(16'h50D1); // read_wdtcon
        emit(16'h50D4); // read_prng
        emit(16'h50D8); // read_status
        emit(16'h50D9); // read_fsr2l
        emit(16'h50DA); // read_fsr2h
        emit(16'h50E0); // read_bsr
        emit(16'h50E1); // read_fsr1l
        emit(16'h50E2); // read_fsr1h
        emit(16'h50E8); // read_wreg
        emit(16'h50E9); // read_fsr0l
        emit(16'h50EA); // read_fsr0h
        emit(16'h50F3); // read_prodl
        emit(16'h50F4); // read_prodh
        emit(16'h50F5); // read_tablat
        emit(16'h50F6); // read_tblptrl
        emit(16'h50F7); // read_tblptrh
        emit(16'h50F8); // read_tblptru
        emit(16'h50F9); // read_pcl (also latches PCLATH/PCLATU!)
        emit(16'h50FA); // read_pclath
        emit(16'h50FB); // read_pclatu
        emit(16'h50FC); // read_stkptr
        emit(16'h50FD); // read_tosl
        emit(16'h50FE); // read_tosh
        emit(16'h50FF); // read_tosu

        // 9. Write PCL/PCLATH/PCLATU (pc_write_pcl), then GOTO 0x0140.
        emit(16'h0E00); // MOVLW 0x00
        emit(16'h6EFB); // MOVWF aPCLATU
        emit(16'h0E02); // MOVLW 0x02
        emit(16'h6EFA); // MOVWF aPCLATH
        emit(16'h0E80); // MOVLW 0x80
        emit(16'h6EF9); // MOVWF aPCL -> pc_write_pcl (skips next word)
        emit(16'h0000); // skipped
        emit(16'hEF40); // GOTO 0x0140 (word 1)
        emit(16'hF001); // GOTO 0x0140 (word 2)

        // ---- Continuation at word 0x0140 ----
        pc = 10'h140;

        // 10. Sleep #1 -> wake via HIGH interrupt -> write marker 0xC3 to ram[0x72].
        emit(16'h0E11); // MOVLW 0x11
        emit(16'h6E74); // MOVWF 0x74 -> notify TB entering sleep #1
        emit(16'h0003); // SLEEP
        emit(16'h0000); // NOP
        emit(16'h0000); // NOP
        emit(16'h0EC3); // MOVLW 0xC3
        emit(16'h6E72); // MOVWF 0x72

        // 11. Sleep #2 -> wake via LOW interrupt -> write marker 0xD4 to ram[0x73].
        emit(16'h0E22); // MOVLW 0x22
        emit(16'h6E75); // MOVWF 0x75 -> notify TB entering sleep #2
        emit(16'h0003); // SLEEP
        emit(16'h0000); // NOP
        emit(16'h0000); // NOP
        emit(16'h0ED4); // MOVLW 0xD4
        emit(16'h6E73); // MOVWF 0x73

        // 12. Signal main test suite complete: ram[0x7F] = 0x5A, then enable WDT and spin in CLRWDT test.
        emit(16'h0E5A); // MOVLW 0x5A
        emit(16'h6E7F); // MOVWF 0x7F -> saw_main_done!

        // 13. Re-enable WDT (write 1 to WDTCON = 0xFFD1), then enter a loop:
        //     At word 0x0158: if ram[0x7E] != 0, execute CLRWDT and clear ram[0x7E].
        emit(16'h0E01); // MOVLW 0x01
        emit(16'h6ED1); // MOVWF aWDTCON (wdt_enabled)
        emit(16'hEF58); // GOTO 0x0158
        emit(16'hF001);

        // ---- WDT test loop at word 0x0158 ----
        pc = 10'h158;
        emit(16'h507E); // MOVF 0x7E, 0, 0 -> Z=1 if ram[0x7E]==0, Z=0 if nonzero
        emit(16'hE0FE); // BZ -2 -> stay at 0x0158 while ram[0x7E]==0
        emit(16'h0004); // CLRWDT (executes when TB sets ram[0x7E]=0xFF!)
        emit(16'h6A7E); // CLRF 0x7E, 0
        emit(16'hEF58); // GOTO 0x0158
        emit(16'hF001);

        // ==== Run simulation ====
        rst_i           = 1'b0;
        int_i           = 2'b00;
        inte_i          = 2'b11; // Enable both high and low interrupts
        inject_iwb_wait = 1'b0;
        inject_dwb_wait = 1'b0;
        iwb_wait_done   = 1'b0;
        dwb_wait_done   = 1'b0;
        saw_main_done   = 1'b0;
        saw_high_isr    = 1'b0;
        saw_low_isr     = 1'b0;
        saw_pre_sleep1  = 1'b0;
        saw_pre_sleep2  = 1'b0;
        saw_sleep_wake1 = 1'b0;
        saw_sleep_wake2 = 1'b0;
        saw_table_write = 1'b0;

        // Hold external reset active and verify wb_rst_o == 1.
        repeat (6) @(posedge clk_i);
        if (wb_rst_o !== 1'b1)
            $fatal(1, "FAIL: wb_rst_o must be 1 during reset");
        checks = checks + 1;

        // Release reset and verify wb_rst_o deasserts cleanly (kills mutant_02).
        @(negedge clk_i);
        rst_i = 1'b1;
        repeat (6) @(posedge clk_i);
        if (wb_rst_o !== 1'b0)
            $fatal(1, "FAIL: wb_rst_o did not deassert after reset");
        checks = checks + 1;

        // Inject brief Wishbone wait states (hits instruction_bus_waiting, data_bus_waiting, quarter_bus_stall).
        inject_iwb_wait = 1'b1;
        inject_dwb_wait = 1'b1;
        repeat (40) @(posedge clk_i);
        inject_iwb_wait = 1'b0;
        inject_dwb_wait = 1'b0;

        // Trigger normal High + Low interrupts during execution.
        repeat (80) @(posedge clk_i);
        int_i = 2'b10;
        repeat (3) @(posedge clk_i);
        int_i = 2'b00;
        repeat (60) @(posedge clk_i);
        int_i = 2'b01;
        repeat (3) @(posedge clk_i);
        int_i = 2'b00;

        // Wait until core signals Sleep #1 entry, wait 16 cycles for SLEEP to settle, then wake with High INT.
        cyc = 0;
        while (!saw_pre_sleep1 && cyc < 3000) begin
            @(posedge clk_i);
            cyc = cyc + 1;
        end
        if (!saw_pre_sleep1)
            $fatal(1, "FAIL: core did not reach Sleep #1");
        repeat (20) @(posedge clk_i);
        int_i = 2'b10;
        repeat (3) @(posedge clk_i);
        int_i = 2'b00;

        // Wait until core signals Sleep #2 entry, then wake with Low INT.
        cyc = 0;
        while (!saw_pre_sleep2 && cyc < 500) begin
            @(posedge clk_i);
            cyc = cyc + 1;
        end
        if (!saw_pre_sleep2)
            $fatal(1, "FAIL: core did not reach Sleep #2");
        repeat (20) @(posedge clk_i);
        int_i = 2'b01;
        repeat (3) @(posedge clk_i);
        int_i = 2'b00;

        // Wait for saw_main_done marker.
        cyc = 0;
        while (!saw_main_done && cyc < 500) begin
            @(posedge clk_i);
            cyc = cyc + 1;
        end

        if (!saw_main_done)
            $fatal(1, "FAIL: main PIC18 program did not reach completion marker");
        if (!saw_high_isr)
            $fatal(1, "FAIL: high-priority ISR did not execute");
        if (!saw_low_isr)
            $fatal(1, "FAIL: low-priority ISR did not execute");
        if (!saw_sleep_wake1 || !saw_sleep_wake2)
            $fatal(1, "FAIL: sleep wake markers missing (%b, %b)", saw_sleep_wake1, saw_sleep_wake2);
        if (!saw_table_write)
            $fatal(1, "FAIL: table write to instruction memory did not occur");

        // Verify computed arithmetic & multiply results written to RAM.
        if (ram[12'h010] !== 8'h00) $fatal(1, "FAIL: ADD 0+0 expected 00 got %h", ram[12'h010]);
        if (ram[12'h011] !== 8'hFE) $fatal(1, "FAIL: ADD 7F+7F expected FE got %h", ram[12'h011]);
        if (ram[12'h012] !== 8'hFE) $fatal(1, "FAIL: ADD FF+FF expected FE got %h", ram[12'h012]);
        if (ram[12'h013] !== 8'h16) $fatal(1, "FAIL: ADDWFC expected 16 got %h", ram[12'h013]);
        if (ram[12'h014] !== 8'h00) $fatal(1, "FAIL: SUB 22-22 expected 00 got %h", ram[12'h014]);
        if (ram[12'h015] !== 8'hE0) $fatal(1, "FAIL: SUB 10-30 expected E0 got %h", ram[12'h015]);
        if (ram[12'h016] !== 8'h3F) $fatal(1, "FAIL: MUL 7*9 expected 3F got %h", ram[12'h016]);
        if (ram[12'h017] !== 8'hFE || ram[12'h018] !== 8'h01)
            $fatal(1, "FAIL: MUL FF*FF expected FE01 got %h%h", ram[12'h017], ram[12'h018]);
        if (ram[12'h019] !== 8'h77) $fatal(1, "FAIL: CALL/RETLW expected 77 got %h", ram[12'h019]);
        if (ram[12'h023] !== 8'hFE) $fatal(1, "FAIL: MOVFF expected FE got %h", ram[12'h023]);
        checks = checks + 15;

        // ---- WDT verification (WSIZ=8 -> overflows at 256 clocks; kills mutant_01 and mutant_03!) ----
        // Run 150 clocks, trigger CLRWDT via ram[0x7E]=0xFF, then run another 180 clocks:
        // Total elapsed = 330 > 256, so if CLRWDT failed (mutant_03) WDT overflows here!
        for (cyc = 0; cyc < 150; cyc = cyc + 1) begin
            @(posedge clk_i);
            if (wb_rst_o !== 1'b0)
                $fatal(1, "FAIL: premature WDT reset at cycle %0d", cyc);
        end
        ram[12'h07E] = 8'hFF; // Request CLRWDT inside PIC18 loop
        for (cyc = 0; cyc < 180; cyc = cyc + 1) begin
            @(posedge clk_i);
            if (wb_rst_o !== 1'b0)
                $fatal(1, "FAIL: WDT reset despite CLRWDT (cycle +%0d)", cyc);
        end
        checks = checks + 1;

        // Now stop kicking WDT and verify it overflows within another 200 clocks (kills mutant_01!).
        wdt_reset_seen = 0;
        for (cyc = 0; cyc < 200; cyc = cyc + 1) begin
            @(posedge clk_i);
            if (wb_rst_o === 1'b1) begin
                wdt_reset_seen = 1;
                cyc = 200;
            end
        end
        if (!wdt_reset_seen)
            $fatal(1, "FAIL: WDT failed to overflow and assert wb_rst_o");
        checks = checks + 1;

        $display("PASS: ae18_core reference testbench (%0d checks)", checks);
        $finish;
    end

    initial begin
        #2000000;
        $fatal(1, "TIMEOUT: ae18_core reference testbench");
    end

endmodule
