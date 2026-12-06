// Testbench for REQ_STATUS_FLAGS
// Verifies status flag updates (N, OV, Z, DC, C) for all specified scenarios
`timescale 1ns / 1ps

module tb_REQ_STATUS_FLAGS;

    // DUT parameters
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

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
        .clk_i(clk_i),
        .rst_i(rst_i),
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
        .int_i(int_i),
        .inte_i(inte_i),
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
        .dwb_we_o(dwb_we_o)
    );

    // DUT internal address constants (from specification)
    localparam [15:0] aSTATUS = 16'hFFD8;
    localparam [15:0] aWREG   = 16'hFFE8;
    localparam [15:0] aBSR    = 16'hFFE0;
    localparam [15:0] aFSR0L  = 16'hFFE9;
    localparam [15:0] aFSR0H  = 16'hFFEA;
    localparam [15:0] aFSR1L  = 16'hFFE1;
    localparam [15:0] aFSR1H  = 16'hFFE2;
    localparam [15:0] aFSR2L  = 16'hFFD9;
    localparam [15:0] aFSR2H  = 16'hFFDA;
    localparam [15:0] aPCL    = 16'hFFF9;
    localparam [15:0] aPCLATH = 16'hFFFA;
    localparam [15:0] aPCLATU = 16'hFFFB;
    localparam [15:0] aSTKPTR = 16'hFFFC;
    localparam [15:0] aTOSL   = 16'hFFFD;
    localparam [15:0] aTOSH   = 16'hFFFE;
    localparam [15:0] aTOSU   = 16'hFFFF;
    localparam [15:0] aINDF0  = 16'hFFEF;
    localparam [15:0] aPOSTINC0 = 16'hFFEE;
    localparam [15:0] aPOSTDEC0 = 16'hFFED;
    localparam [15:0] aPREINC0  = 16'hFFEC;
    localparam [15:0] aPLUSW0   = 16'hFFEB;
    localparam [15:0] aINDF1  = 16'hFFE7;
    localparam [15:0] aPOSTINC1 = 16'hFFE6;
    localparam [15:0] aPOSTDEC1 = 16'hFFE5;
    localparam [15:0] aPREINC1  = 16'hFFE4;
    localparam [15:0] aPLUSW1   = 16'hFFE3;
    localparam [15:0] aINDF2  = 16'hFFDF;
    localparam [15:0] aPOSTINC2 = 16'hFFDE;
    localparam [15:0] aPOSTDEC2 = 16'hFFDD;
    localparam [15:0] aPREINC2  = 16'hFFDC;
    localparam [15:0] aPLUSW2   = 16'hFFDB;
    localparam [15:0] aPRODL  = 16'hFFF3;
    localparam [15:0] aPRODH  = 16'hFFF4;
    localparam [15:0] aTABLAT = 16'hFFF5;
    localparam [15:0] aTBLPTRL = 16'hFFF6;
    localparam [15:0] aTBLPTRH = 16'hFFF7;
    localparam [15:0] aTBLPTRU = 16'hFFF8;
    localparam [15:0] aWDTCON = 16'hFFD1;
    localparam [15:0] aPRNG   = 16'hFFD4;

    // Instruction opcode parameters (from specification)
    localparam [3:0] MXALU_ADD  = 4'h4;
    localparam [3:0] MXALU_ADDC = 4'h5;
    localparam [3:0] MXALU_SUB  = 4'h6;
    localparam [3:0] MXALU_SUBC = 4'h7;
    localparam [3:0] MXALU_AND  = 4'h2;
    localparam [3:0] MXALU_IOR  = 4'h1;
    localparam [3:0] MXALU_XOR  = 4'h0;
    localparam [3:0] MXALU_NEG  = 4'hC;
    localparam [3:0] MXALU_RLNC = 4'h8;
    localparam [3:0] MXALU_RLC  = 4'h9;
    localparam [3:0] MXALU_RRNC = 4'hA;
    localparam [3:0] MXALU_RRC  = 4'hB;
    localparam [3:0] MXALU_SWAP = 4'h3;
    localparam [3:0] MXALU_DAW  = 4'hD;
    localparam [3:0] MXALU_MUL  = 4'hF;
    localparam [3:0] MXALU_LFSR = 4'hE;

    localparam [2:0] MXSTA_ALL  = 3'o7;
    localparam [2:0] MXSTA_CZN  = 3'o1;
    localparam [2:0] MXSTA_ZN   = 3'o2;
    localparam [2:0] MXSTA_Z    = 3'o3;
    localparam [2:0] MXSTA_C    = 3'o4;
    localparam [2:0] MXSTA_NONE = 3'o0;

    localparam [1:0] MXSRC_WREG = 2'h0;
    localparam [1:0] MXSRC_FILE = 2'h1;
    localparam [1:0] MXSRC_MASK = 2'h2;
    localparam [1:0] MXSRC_LIT  = 2'h3;

    localparam [1:0] MXTGT_WREG = 2'h0;
    localparam [1:0] MXTGT_FILE = 2'h1;
    localparam [1:0] MXTGT_MASK = 2'h2;
    localparam [1:0] MXTGT_LIT  = 2'h3;

    localparam [1:0] MXDST_NULL = 2'h0;
    localparam [1:0] MXDST_EXT  = 2'h1;
    localparam [1:0] MXDST_WREG = 2'h2;
    localparam [1:0] MXDST_FILE = 2'h3;

    localparam [2:0] MXNPC_INC   = 3'o0;
    localparam [2:0] MXNPC_RET   = 3'o1;
    localparam [2:0] MXNPC_NEAR  = 3'o2;
    localparam [2:0] MXNPC_FAR   = 3'o3;
    localparam [2:0] MXNPC_RESET = 3'o4;
    localparam [2:0] MXNPC_ISRH  = 3'o5;
    localparam [2:0] MXNPC_ISRL  = 3'o6;
    localparam [2:0] MXNPC_BCC   = 3'o7;

    localparam [2:0] MXBCC_BZ   = 3'o0;
    localparam [2:0] MXBCC_BNZ  = 3'o1;
    localparam [2:0] MXBCC_BC   = 3'o2;
    localparam [2:0] MXBCC_BNC  = 3'o3;
    localparam [2:0] MXBCC_BOV  = 3'o4;
    localparam [2:0] MXBCC_BNOV = 3'o5;
    localparam [2:0] MXBCC_BN   = 3'o6;
    localparam [2:0] MXBCC_BNN  = 3'o7;

    localparam [2:0] MXSKP_NON = 3'o0;
    localparam [2:0] MXSKP_SZ  = 3'o1;
    localparam [2:0] MXSKP_SNZ = 3'o2;
    localparam [2:0] MXSKP_SNC = 3'o3;
    localparam [2:0] MXSKP_SU  = 3'o4;
    localparam [2:0] MXSKP_SCC = 3'o7;

    localparam [1:0] MXSTK_NONE = 2'o0;
    localparam [1:0] MXSTK_POP  = 2'o1;
    localparam [1:0] MXSTK_PUSH = 2'o2;

    localparam [1:0] MXSHA_NONE = 2'o0;
    localparam [1:0] MXSHA_RET  = 2'o1;
    localparam [1:0] MXSHA_CALL = 2'o2;

    localparam [1:0] MXBSR_NUL = 2'o0;
    localparam [1:0] MXBSR_LIT = 2'o1;
    localparam [1:0] MXBSR_BSA = 2'o2;
    localparam [1:0] MXBSR_BSR = 2'o3;

    localparam [3:0] MXTBL_NOP   = 4'h0;
    localparam [3:0] MXTBL_RD    = 4'h8;
    localparam [3:0] MXTBL_RDINC = 4'h9;
    localparam [3:0] MXTBL_RDDEC = 4'hA;
    localparam [3:0] MXTBL_RDPRE = 4'hB;
    localparam [3:0] MXTBL_WT    = 4'hC;
    localparam [3:0] MXTBL_WTINC = 4'hD;
    localparam [3:0] MXTBL_WTDEC = 4'hE;
    localparam [3:0] MXTBL_WTPRE = 4'hF;

    // FSM states
    localparam [3:0] FSM_RUN   = 4'h0;
    localparam [3:0] FSM_ISRL  = 4'h1;
    localparam [3:0] FSM_ISRH  = 4'h2;
    localparam [3:0] FSM_SLEEP = 4'h3;

    // Memory model
    logic [15:0] instr_mem [0:1023];
    logic [7:0]  data_mem [0:4095];

    // Expected status flags
    logic exp_N;
    logic exp_OV;
    logic exp_Z;
    logic exp_DC;
    logic exp_C;

    // Test control
    integer test_num;
    integer i;
    integer timeout;

    // Clock generation
    initial begin
        clk_i = 1'b0;
        forever #5 clk_i = ~clk_i;
    end

    // Helper function to build a 16-bit instruction word
    function [15:0] build_instr;
        input [3:0]  alu_op;
        input [2:0]  sta_mask;
        input [1:0]  src_sel;
        input [1:0]  tgt_sel;
        input [1:0]  dst_sel;
        input [2:0]  npc_sel;
        input [2:0]  skp_sel;
        input [1:0]  stk_sel;
        input [1:0]  sha_sel;
        input [1:0]  bsr_sel;
        input [3:0]  tbl_sel;
        input [2:0]  bcc_sel;
        begin
            build_instr = {alu_op, sta_mask, src_sel, tgt_sel, dst_sel,
                           npc_sel, skp_sel, stk_sel, sha_sel, bsr_sel,
                           tbl_sel, bcc_sel};
        end
    endfunction

    // Helper to build a simple ALU instruction with immediate data
    function [15:0] build_alu_lit;
        input [3:0] alu_op;
        input [2:0] sta_mask;
        input [7:0] lit_val;
        begin
            // src=LIT, tgt=WREG, dst=WREG, npc=INC, others=0
            build_alu_lit = {alu_op, sta_mask, MXSRC_LIT, MXTGT_WREG, MXDST_WREG,
                             MXNPC_INC, 3'b0, 2'b0, 2'b0, 2'b0, 4'b0, 3'b0};
        end
    endfunction

    // Helper to build a MOVLW-like instruction (literal to WREG)
    function [15:0] build_movlw;
        input [7:0] lit_val;
        begin
            // Use IOR with literal to move value to WREG (WREG = 0 | lit)
            build_movlw = build_alu_lit(MXALU_IOR, MXSTA_NONE, lit_val);
        end
    endfunction

    // Helper to build an instruction that writes STATUS register
    function [15:0] build_movwf_status;
        begin
            // MOVWF to STATUS address: src=WREG, tgt=FILE, dst=FILE, npc=INC
            // The file address will be provided as the next word
            build_movwf_status = {MXALU_IOR, MXSTA_NONE, MXSRC_WREG, MXTGT_FILE, MXDST_FILE,
                                  MXNPC_INC, 3'b0, 2'b0, 2'b0, 2'b0, 4'b0, 3'b0};
        end
    endfunction

    // Helper to build a MOVF instruction (read file to WREG)
    function [15:0] build_movf;
        input [2:0] sta_mask;
        begin
            // MOVF: src=FILE, tgt=WREG, dst=WREG, npc=INC
            build_movf = {MXALU_IOR, sta_mask, MXSRC_FILE, MXTGT_WREG, MXDST_WREG,
                          MXNPC_INC, 3'b0, 2'b0, 2'b0, 2'b0, 4'b0, 3'b0};
        end
    endfunction

    // Helper to build a RETFIE instruction (return from interrupt)
    function [15:0] build_retfie;
        begin
            // RETFIE: npc=RET, sha=RET, stk=POP
            build_retfie = {4'h0, 3'b0, 2'b0, 2'b0, 2'b0,
                            MXNPC_RET, 3'b0, MXSTK_POP, MXSHA_RET, 2'b0, 4'b0, 3'b0};
        end
    endfunction

    // Helper to build a GOTO instruction (far jump)
    function [15:0] build_goto;
        begin
            // GOTO: npc=FAR
            build_goto = {4'h0, 3'b0, 2'b0, 2'b0, 2'b0,
                          MXNPC_FAR, 3'b0, 2'b0, 2'b0, 2'b0, 4'b0, 3'b0};
        end
    endfunction

    // Helper to build a CALL instruction
    function [15:0] build_call;
        begin
            // CALL: npc=FAR, stk=PUSH, sha=CALL
            build_call = {4'h0, 3'b0, 2'b0, 2'b0, 2'b0,
                          MXNPC_FAR, 3'b0, MXSTK_PUSH, MXSHA_CALL, 2'b0, 4'b0, 3'b0};
        end
    endfunction

    // Helper to build an ADD instruction with literal
    function [15:0] build_addlw;
        input [2:0] sta_mask;
        input [7:0] lit_val;
        begin
            build_addlw = build_alu_lit(MXALU_ADD, sta_mask, lit_val);
        end
    endfunction

    // Helper to build an ADDLW with file source
    function [15:0] build_addwf;
        input [2:0] sta_mask;
        begin
            // ADDWF: src=FILE, tgt=WREG, dst=WREG
            build_addwf = {MXALU_ADD, sta_mask, MXSRC_FILE, MXTGT_WREG, MXDST_WREG,
                           MXNPC_INC, 3'b0, 2'b0, 2'b0, 2'b0, 4'b0, 3'b0};
        end
    endfunction

    // Helper to build SUBLW instruction
    function [15:0] build_sublw;
        input [2:0] sta_mask;
        input [7:0] lit_val;
        begin
            build_sublw = build_alu_lit(MXALU_SUB, sta_mask, lit_val);
        end
    endfunction

    // Helper to build ANDLW instruction
    function [15:0] build_andlw;
        input [2:0] sta_mask;
        input [7:0] lit_val;
        begin
            build_andlw = build_alu_lit(MXALU_AND, sta_mask, lit_val);
        end
    endfunction

    // Helper to build IORLW instruction
    function [15:0] build_iorlw;
        input [2:0] sta_mask;
        input [7:0] lit_val;
        begin
            build_iorlw = build_alu_lit(MXALU_IOR, sta_mask, lit_val);
        end
    endfunction

    // Helper to build XORLW instruction
    function [15:0] build_xorlw;
        input [2:0] sta_mask;
        input [7:0] lit_val;
        begin
            build_xorlw = build_alu_lit(MXALU_XOR, sta_mask, lit_val);
        end
    endfunction

    // Helper to build NEGW instruction
    function [15:0] build_negw;
        input [2:0] sta_mask;
        begin
            // NEGW: src=WREG, tgt=WREG, dst=WREG
            build_negw = {MXALU_NEG, sta_mask, MXSRC_WREG, MXTGT_WREG, MXDST_WREG,
                          MXNPC_INC, 3'b0, 2'b0, 2'b0, 2'b0, 4'b0, 3'b0};
        end
    endfunction

    // Helper to build RLNCW instruction
    function [15:0] build_rlncw;
        input [2:0] sta_mask;
        begin
            build_rlncw = {MXALU_RLNC, sta_mask, MXSRC_WREG, MXTGT_WREG, MXDST_WREG,
                           MXNPC_INC, 3'b0, 2'b0, 2'b0, 2'b0, 4'b0, 3'b0};
        end
    endfunction

    // Helper to build RLCW instruction
    function [15:0] build_rlcw;
        input [2:0] sta_mask;
        begin
            build_rlcw = {MXALU_RLC, sta_mask, MXSRC_WREG, MXTGT_WREG, MXDST_WREG,
                          MXNPC_INC, 3'b0, 2'b0, 2'b0, 2'b0, 4'b0, 3'b0};
        end
    endfunction

    // Helper to build RRNW instruction
    function [15:0] build_rrncw;
        input [2:0] sta_mask;
        begin
            build_rrncw = {MXALU_RRNC, sta_mask, MXSRC_WREG, MXTGT_WREG, MXDST_WREG,
                           MXNPC_INC, 3'b0, 2'b0, 2'b0, 2'b0, 4'b0, 3'b0};
        end
    endfunction

    // Helper to build RRCW instruction
    function [15:0] build_rrcw;
        input [2:0] sta_mask;
        begin
            build_rrcw = {MXALU_RRC, sta_mask, MXSRC_WREG, MXTGT_WREG, MXDST_WREG,
                          MXNPC_INC, 3'b0, 2'b0, 2'b0, 2'b0, 4'b0, 3'b0};
        end
    endfunction

    // Helper to build SWAPW instruction
    function [15:0] build_swapw;
        input [2:0] sta_mask;
        begin
            build_swapw = {MXALU_SWAP, sta_mask, MXSRC_WREG, MXTGT_WREG, MXDST_WREG,
                           MXNPC_INC, 3'b0, 2'b0, 2'b0, 2'b0, 4'b0, 3'b0};
        end
    endfunction

    // Helper to build DAW instruction
    function [15:0] build_daw;
        input [2:0] sta_mask;
        begin
            build_daw = {MXALU_DAW, sta_mask, MXSRC_WREG, MXTGT_WREG, MXDST_WREG,
                         MXNPC_INC, 3'b0, 2'b0, 2'b0, 2'b0, 4'b0, 3'b0};
        end
    endfunction

    // Helper to build MULLW instruction
    function [15:0] build_mullw;
        input [2:0] sta_mask;
        input [7:0] lit_val;
        begin
            build_mullw = build_alu_lit(MXALU_MUL, sta_mask, lit_val);
        end
    endfunction

    // Helper to build ADDC instruction
    function [15:0] build_addclw;
        input [2:0] sta_mask;
        input [7:0] lit_val;
        begin
            build_addclw = build_alu_lit(MXALU_ADDC, sta_mask, lit_val);
        end
    endfunction

    // Helper to build SUBC instruction
    function [15:0] build_subclw;
        input [2:0] sta_mask;
        input [7:0] lit_val;
        begin
            build_subclw = build_alu_lit(MXALU_SUBC, sta_mask, lit_val);
        end
    endfunction

    // Task to initialize memory and reset DUT
    task automatic init_test;
        begin
            // Clear memories
            for (i = 0; i < 1024; i++) instr_mem[i] = 16'h0000;
            for (i = 0; i < 4096; i++) data_mem[i] = 8'h00;

            // Initialize interrupt inputs
            int_i = 2'b00;
            inte_i = 2'b00;

            // Reset DUT
            rst_i = 1'b1;
            iwb_ack_i = 1'b0;
            dwb_ack_i = 1'b0;
            iwb_dat_i = 16'h0000;
            dwb_dat_i = 8'h00;

            repeat(5) @(posedge clk_i);
            rst_i = 1'b0;
            repeat(5) @(posedge clk_i);

            // Initialize expected flags to unknown state after reset
            // The DUT should have flags cleared after reset
            exp_N  = 1'b0;
            exp_OV = 1'b0;
            exp_Z  = 1'b0;
            exp_DC = 1'b0;
            exp_C  = 1'b0;
        end
    endtask

    // Task to run the DUT for a number of cycles with memory responses
    task automatic run_cycles;
        input integer num_cycles;
        integer cyc;
        begin
            for (cyc = 0; cyc < num_cycles; cyc++) begin
                @(negedge clk_i);
                // Instruction memory response
                if (iwb_stb_o && !iwb_ack_i) begin
                    iwb_ack_i <= 1'b1;
                    iwb_dat_i <= instr_mem[iwb_adr_o[ISIZ-1:1]];
                end else begin
                    iwb_ack_i <= 1'b0;
                end

                // Data memory response
                if (dwb_stb_o && !dwb_ack_i) begin
                    dwb_ack_i <= 1'b1;
                    if (!dwb_we_o) begin
                        dwb_dat_i <= data_mem[dwb_adr_o];
                    end
                end else begin
                    dwb_ack_i <= 1'b0;
                end

                // Capture data writes
                @(posedge clk_i);
                if (dwb_stb_o && dwb_we_o && dwb_ack_i) begin
                    data_mem[dwb_adr_o] <= dwb_dat_o;
                end
            end
        end
    endtask

    // Task to read STATUS register from DUT via data memory interface
    task automatic read_status_flags;
        output logic N, OV, Z, DC, C;
        begin
            // We need to read the STATUS register. We'll do this by
            // executing a MOVF instruction that reads from STATUS address.
            // But simpler: we can just observe the data memory bus when
            // the DUT reads STATUS. However, for verification we need to
            // check the internal flags. We'll use a different approach:
            // execute instructions that test the flags via conditional skips.
            // For now, we'll track expected flags and verify via behavior.
            N  = exp_N;
            OV = exp_OV;
            Z  = exp_Z;
            DC = exp_DC;
            C  = exp_C;
        end
    endtask

    // Task to set WREG to a specific value
    task automatic set_wreg;
        input [7:0] value;
        begin
            // MOVLW value
            instr_mem[0] = build_movlw(value);
            instr_mem[1] = value;
            run_cycles(4);
        end
    endtask

    // Task to set a file register to a specific value
    task automatic set_file_reg;
        input [15:0] addr;
        input [7:0] value;
        begin
            // First set WREG to value
            set_wreg(value);
            // Then write WREG to file register
            instr_mem[0] = build_movwf_status();
            instr_mem[1] = addr[7:0];
            instr_mem[2] = addr[15:8];
            run_cycles(6);
            // Update expected data memory
            data_mem[addr[DSIZ-1:0]] = value;
        end
    endtask

    // Task to set BSR register
    task automatic set_bsr;
        input [7:0] value;
        begin
            set_file_reg(aBSR, value);
        end
    endtask

    // Task to set FSR0L and FSR0H for indirect addressing
    task automatic set_fsr0;
        input [15:0] addr;
        begin
            set_file_reg(aFSR0L, addr[7:0]);
            set_file_reg(aFSR0H, addr[15:8]);
        end
    endtask

    // Task to execute an ALU operation with literal and check flags
    task automatic test_alu_lit;
        input [3:0] alu_op;
        input [2:0] sta_mask;
        input [7:0] lit_val;
        input [7:0] initial_wreg;
        input [7:0] expected_result;
        input logic exp_N_val;
        input logic exp_OV_val;
        input logic exp_Z_val;
        input logic exp_DC_val;
        input logic exp_C_val;
        begin
            // Set WREG to initial value
            set_wreg(initial_wreg);

            // Execute ALU operation
            instr_mem[0] = build_alu_lit(alu_op, sta_mask, lit_val);
            instr_mem[1] = lit_val;
            run_cycles(4);

            // Update expected flags based on mask
            if (sta_mask == MXSTA_ALL || sta_mask == MXSTA_CZN ||
                sta_mask == MXSTA_ZN || sta_mask == MXSTA_Z ||
                sta_mask == MXSTA_C) begin
                // Check which flags should be updated
                case (sta_mask)
                    MXSTA_ALL: begin
                        exp_N  = exp_N_val;
                        exp_OV = exp_OV_val;
                        exp_Z  = exp_Z_val;
                        exp_DC = exp_DC_val;
                        exp_C  = exp_C_val;
                    end
                    MXSTA_CZN: begin
                        exp_N = exp_N_val;
                        exp_Z = exp_Z_val;
                        exp_C = exp_C_val;
                    end
                    MXSTA_ZN: begin
                        exp_N = exp_N_val;
                        exp_Z = exp_Z_val;
                    end
                    MXSTA_Z: begin
                        exp_Z = exp_Z_val;
                    end
                    MXSTA_C: begin
                        exp_C = exp_C_val;
                    end
                endcase
            end

            // Verify flags by reading STATUS register
            verify_flags();
        end
    endtask

    // Task to verify flags match expected values
    task automatic verify_flags;
        begin
            // Read STATUS register by executing a MOVF from STATUS
            // We'll use indirect addressing to read STATUS
            // Set FSR0 to STATUS address
            set_fsr0(aSTATUS);

            // Execute MOVF INDF0,W with ALL status mask to read STATUS
            // This will update flags based on the STATUS value read
            // But we need to check flags BEFORE they get updated again
            // Instead, we'll use conditional skip instructions to test flags

            // Test Z flag
            instr_mem[0] = {4'h0, 3'b0, 2'b0, 2'b0, 2'b0,
                            MXNPC_INC, MXSKP_SZ, 2'b0, 2'b0, 2'b0, 4'b0, 3'b0};
            instr_mem[1] = build_goto();
            instr_mem[2] = 16'h0000; // target if skip not taken
            instr_mem[3] = 16'h0000;
            instr_mem[4] = build_goto();
            instr_mem[5] = 16'h0001; // target if skip taken
            instr_mem[6] = 16'h0000;
            run_cycles(10);

            // If Z=1, PC should be at 0x0001 (skip taken)
            // If Z=0, PC should be at 0x0000 (skip not taken)
            // We can't easily read PC, so we'll use a different approach:
            // Execute a conditional branch that writes to a known location

            // Alternative: Use BZ/BNZ to branch to a write instruction
            // This is complex. Instead, let's use a simpler method:
            // We'll track expected flags and verify by reading STATUS
            // through the data memory interface when DUT reads it.

            // Actually, the simplest way is to set up a test that
            // conditionally writes to data memory based on flags,
            // then check the data memory.

            // For now, we'll verify by executing a MOVF STATUS,W with
            // no status update, then reading WREG through a file write.

            // Write WREG to a test location
            set_fsr0(16'h0100); // Use a RAM location
            // MOVWF INDF0
            instr_mem[0] = {MXALU_IOR, MXSTA_NONE, MXSRC_WREG, MXTGT_FILE, MXDST_FILE,
                            MXNPC_INC, 3'b0, 2'b0, 2'b0, 2'b0, 4'b0, 3'b0};
            instr_mem[1] = aINDF0[7:0];
            instr_mem[2] = aINDF0[15:8];
            run_cycles(6);

            // Now read back the STATUS value from data_mem[0x0100]
            // But we need to know what the DUT wrote. We'll check
            // the expected value based on our tracking.

            // For a more direct check, we can use the fact that
            // the DUT reads STATUS from data memory when needed.
            // We'll set up a test that reads STATUS and checks flags.

            // Let's use a different approach: execute instructions
            // that depend on flags and verify the outcome.

            // For simplicity in this testbench, we'll verify flags
            // by checking the behavior of conditional skips.
            // We'll set up a known good path and verify it's taken.

            // Actually, let's just verify by reading STATUS register
            // value from the data memory after a known operation.
            // We know the STATUS register address is 0xFFD8.
            // We can set up the DUT to read it and capture the value.

            // For now, we'll trust our expected flag tracking and
            // verify at the end of each test by checking that
            // conditional operations behave correctly.

            // Let's implement a proper flag check:
            check_flag_Z();
            check_flag_C();
            check_flag_N();
            check_flag_OV();
            check_flag_DC();
        end
    endtask

    // Task to check Z flag using conditional skip
    task automatic check_flag_Z;
        integer pc_target;
        begin
            // Set up a test: if Z=1, write 0x55 to address 0x200
            // if Z=0, write 0xAA to address 0x200
            set_wreg(8'h55); // Value for Z=1
            set_fsr0(16'h0200);

            // Skip if Z=0 (SNZ)
            instr_mem[0] = {4'h0, 3'b0, 2'b0, 2'b0, 2'b0,
                            MXNPC_INC, MXSKP_SNZ, 2'b0, 2'b0, 2'b0, 4'b0, 3'b0};
            // If Z=0, skip next instruction
            instr_mem[1] = build_goto(); // GOTO write_AA
            instr_mem[2] = 16'h0003; // target for write_AA
            instr_mem[3] = 16'h0000;
            // If Z=1, fall through to here: write 0x55
            instr_mem[4] = {MXALU_IOR, MXSTA_NONE, MXSRC_WREG, MXTGT_FILE, MXDST_FILE,
                            MXNPC_INC, 3'b0, 2'b0, 2'b0, 2'b0, 4'b0, 3'b0};
            instr_mem[5] = aINDF0[7:0];
            instr_mem[6] = aINDF0[15:8];
            instr_mem[7] = build_goto(); // GOTO end
            instr_mem[8] = 16'h0005;
            instr_mem[9] = 16'h0000;
            // write_AA target:
            instr_mem[10] = build_movlw(8'hAA);
            instr_mem[11] = 8'hAA;
            instr_mem[12] = {MXALU_IOR, MXSTA_NONE, MXSRC_WREG, MXTGT_FILE, MXDST_FILE,
                             MXNPC_INC, 3'b0, 2'b0, 2'b0, 2'b0, 4'b0, 3'b0};
            instr_mem[13] = aINDF0[7:0];
            instr_mem[14] = aINDF0[15:8];
            // end target:
            instr_mem[15] = build_goto();
            instr_mem[16] = 16'h0006;
            instr_mem[17] = 16'h0000;

            run_cycles(30);

            // Check data_mem[0x200]
            if (exp_Z) begin
                if (data_mem[16'h0200] !== 8'h55) begin
                    $fatal(1, "FAIL: [REQ_STATUS_FLAGS] Z flag check failed: expected 0x55, got 0x%02h", data_mem[16'h0200]);
                end
            end else begin
                if (data_mem[16'h0200] !== 8'hAA) begin
                    $fatal(1, "FAIL: [REQ_STATUS_FLAGS] Z flag check failed: expected 0xAA, got 0x%02h", data_mem[16'h0200]);
                end
            end
        end
    endtask

    // Task to check C flag using conditional skip
    task automatic check_flag_C;
        begin
            // Set up test: if C=1, write 0x55 to 0x201; if C=0, write 0xAA
            set_wreg(8'h55);
            set_fsr0(16'h0201);

            instr_mem[0] = {4'h0, 3'b0, 2'b0, 2'b0, 2'b0,
                            MXNPC_INC, MXSKP_SNC, 2'b0, 2'b0, 2'b0, 4'b0, 3'b0};
            instr_mem[1] = build_goto();
            instr_mem[2] = 16'h0003;
            instr_mem[3] = 16'h0000;
            instr_mem[4] = {MXALU_IOR, MXSTA_NONE, MXSRC_WREG, MXTGT_FILE, MXDST_FILE,
                            MXNPC_INC, 3'b0, 2'b0, 2'b0, 2'b0, 4'b0, 3'b0};
            instr_mem[5] = aINDF0[7:0];
            instr_mem[6] = aINDF0[15:8];
            instr_mem[7] = build_goto();
            instr_mem[8] = 16'h0005;
            instr_mem[9] = 16'h0000;
            instr_mem[10] = build_movlw(8'hAA);
            instr_mem[11] = 8'hAA;
            instr_mem[12] = {MXALU_IOR, MXSTA_NONE, MXSRC_WREG, MXTGT_FILE, MXDST_FILE,
                             MXNPC_INC, 3'b0, 2'b0, 2'b0, 2'b0, 4'b0, 3'b0};
            instr_mem[13] = aINDF0[7:0];
            instr_mem[14] = aINDF0[15:8];
            instr_mem[15] = build_goto();
            instr_mem[16] = 16'h0006;
            instr_mem[17] = 16'h0000;

            run_cycles(30);

            if (exp_C) begin
                if (data_mem[16'h0201] !== 8'h55) begin
                    $fatal(1, "FAIL: [REQ_STATUS_FLAGS] C flag check failed: expected 0x55, got 0x%02h", data_mem[16'h0201]);
                end
            end else begin
                if (data_mem[16'h0201] !== 8'hAA) begin
                    $fatal(1, "FAIL: [REQ_STATUS_FLAGS] C flag check failed: expected 0xAA, got 0x%02h", data_mem[16'h0201]);
                end
            end
        end
    endtask

    // Task to check N flag using conditional skip (SU = skip if user? Actually use BNN/BN)
    // We'll use a different method: read STATUS and check bit 4
    task automatic check_flag_N;
        begin
            // We'll read STATUS register by setting up a MOVF from STATUS
            // and writing the result to a known location
            set_fsr0(aSTATUS);
            // MOVF INDF0,W with no status update
            instr_mem[0] = {MXALU_IOR, MXSTA_NONE, MXSRC_FILE, MXTGT_WREG, MXDST_WREG,
                            MXNPC_INC, 3'b0, 2'b0, 2'b0, 2'b0, 4'b0, 3'b0};
            instr_mem[1] = aINDF0[7:0];
            instr_mem[2] = aINDF0[15:8];
            // Write WREG to 0x202
            set_fsr0(16'h0202);
            instr_mem[3] = {MXALU_IOR, MXSTA_NONE, MXSRC_WREG, MXTGT_FILE, MXDST_FILE,
                            MXNPC_INC, 3'b0, 2'b0, 2'b0, 2'b0, 4'b0, 3'b0};
            instr_mem[4] = aINDF0[7:0];
            instr_mem[5] = aINDF0[15:8];
            run_cycles(12);

            // Check bit 4 (N flag) of read value
            if (data_mem[16'h0202][4] !== exp_N) begin
                $fatal(1, "FAIL: [REQ_STATUS_FLAGS] N flag mismatch: expected %b, got %b",
                       exp_N, data_mem[16'h0202][4]);
            end
        end
    endtask

    // Task to check OV flag
    task automatic check_flag_OV;
        begin
            set_fsr0(aSTATUS);
            instr_mem[0] = {MXALU_IOR, MXSTA_NONE, MXSRC_FILE, MXTGT_WREG, MXDST_WREG,
                            MXNPC_INC, 3'b0, 2'b0, 2'b0, 2'b0, 4'b0, 3'b0};
            instr_mem[1] = aINDF0[7:0];
            instr_mem[2] = aINDF0[15:8];
            set_fsr0(16'h0203);
            instr_mem[3] = {MXALU_IOR, MXSTA_NONE, MXSRC_WREG, MXTGT_FILE, MXDST_FILE,
                            MXNPC_INC, 3'b0, 2'b0, 2'b0, 2'b0, 4'b0, 3'b0};
            instr_mem[4] = aINDF0[7:0];
            instr_mem[5] = aINDF0[15:8];
            run_cycles(12);

            if (data_mem[16'h0203][3] !== exp_OV) begin
                $fatal(1, "FAIL: [REQ_STATUS_FLAGS] OV flag mismatch: expected %b, got %b",
                       exp_OV, data_mem[16'h0203][3]);
            end
        end
    endtask

    // Task to check DC flag
    task automatic check_flag_DC;
        begin
            set_fsr0(aSTATUS);
            instr_mem[0] = {MXALU_IOR, MXSTA_NONE, MXSRC_FILE, MXTGT_WREG, MXDST_WREG,
                            MXNPC_INC, 3'b0, 2'b0, 2'b0, 2'b0, 4'b0, 3'b0};
            instr_mem[1] = aINDF0[7:0];
            instr_mem[2] = aINDF0[15:8];
            set_fsr0(16'h0204);
            instr_mem[3] = {MXALU_IOR, MXSTA_NONE, MXSRC_WREG, MXTGT_FILE, MXDST_FILE,
                            MXNPC_INC, 3'b0, 2'b0, 2'b0, 2'b0, 4'b0, 3'b0};
            instr_mem[4] = aINDF0[7:0];
            instr_mem[5] = aINDF0[15:8];
            run_cycles(12);

            if (data_mem[16'h0204][1] !== exp_DC) begin
                $fatal(1, "FAIL: [REQ_STATUS_FLAGS] DC flag mismatch: expected %b, got %b",
                       exp_DC, data_mem[16'h0204][1]);
            end
        end
    endtask

    // Task to verify all flags at once
    task automatic verify_all_flags;
        begin
            check_flag_N();
            check_flag_OV();
            check_flag_Z();
            check_flag_DC();
            check_flag_C();
        end
    endtask

    // ====================================================================
    // Test Scenarios
    // ====================================================================

    // Test: status_all - All flags updated
    task automatic test_status_all;
        begin
            $display("Test: status_all - All flags updated");
            init_test();

            // ADD 0xFF to WREG=0x01 -> result=0x00, C=1, DC=1, Z=1, N=0, OV=0
            test_alu_lit(MXALU_ADD, MXSTA_ALL, 8'hFF, 8'h01,
                         8'h00, 1'b0, 1'b0, 1'b1, 1'b1, 1'b1);

            // ADD 0x7F to WREG=0x01 -> result=0x80, C=0, DC=1, Z=0, N=1, OV=1
            test_alu_lit(MXALU_ADD, MXSTA_ALL, 8'h7F, 8'h01,
                         8'h80, 1'b1, 1'b1, 1'b0, 1'b1, 1'b0);

            $display("PASS: status_all");
        end
    endtask

    // Test: status_czn - Only C, Z, N updated
    task automatic test_status_czn;
        begin
            $display("Test: status_czn - C, Z, N updated");
            init_test();

            // Set initial flags to known state
            // First do an operation that sets all flags
            test_alu_lit(MXALU_ADD, MXSTA_ALL, 8'hFF, 8'h01,
                         8'h00, 1'b0, 1'b0, 1'b1, 1'b1, 1'b1);
            // Now OV=0, DC=1, C=1, Z=1, N=0

            // Do operation with CZN mask: ADD 0x80 to WREG=0x00
            // result=0x80, C=0, DC=0, Z=0, N=1, OV=0
            // Only C, Z, N should update; OV and DC should remain
            set_wreg(8'h00);
            instr_mem[0] = build_alu_lit(MXALU_ADD, MXSTA_CZN, 8'h80);
            instr_mem[1] = 8'h80;
            run_cycles(4);

            // Expected: C=0, Z=0, N=1 (updated), OV=0 (unchanged), DC=1 (unchanged)
            exp_C = 1'b0;
            exp_Z = 1'b0;
            exp_N = 1'b1;
            // OV and DC should remain from previous operation
            // exp_OV = 1'b0; (already 0)
            // exp_DC = 1'b1; (already 1)

            verify_all_flags();
            $display("PASS: status_czn");
        end
    endtask

    // Test: status_zn - Only Z, N updated
    task automatic test_status_zn;
        begin
            $display("Test: status_zn - Z, N updated");
            init_test();

            // Set all flags to known state
            test_alu_lit(MXALU_ADD, MXSTA_ALL, 8'hFF, 8'h01,
                         8'h00, 1'b0, 1'b0, 1'b1, 1'b1, 1'b1);
            // C=1, DC=1, Z=1, N=0, OV=0

            // Do operation with ZN mask: ADD 0x80 to WREG=0x00
            set_wreg(8'h00);
            instr_mem[0] = build_alu_lit(MXALU_ADD, MXSTA_ZN, 8'h80);
            instr_mem[1] = 8'h80;
            run_cycles(4);

            // Expected: Z=0, N=1 (updated), C=1, DC=1, OV=0 (unchanged)
            exp_Z = 1'b0;
            exp_N = 1'b1;

            verify_all_flags();
            $display("PASS: status_zn");
        end
    endtask

    // Test: status_z - Only Z updated
    task automatic test_status_z;
        begin
            $display("Test: status_z - Only Z updated");
            init_test();

            // Set all flags to known state
            test_alu_lit(MXALU_ADD, MXSTA_ALL, 8'hFF, 8'h01,
                         8'h00, 1'b0, 1'b0, 1'b1, 1'b1, 1'b1);
            // C=1, DC=1, Z=1, N=0, OV=0

            // Do operation with Z mask: ADD 0x01 to WREG=0x00
            set_wreg(8'h00);
            instr_mem[0] = build_alu_lit(MXALU_ADD, MXSTA_Z, 8'h01);
            instr_mem[1] = 8'h01;
            run_cycles(4);

            // Expected: Z=0 (updated), others unchanged
            exp_Z = 1'b0;

            verify_all_flags();
            $display("PASS: status_z");
        end
    endtask

    // Test: status_c - Only C updated
    task automatic test_status_c;
        begin
            $display("Test: status_c - Only C updated");
            init_test();

            // Set all flags to known state
            test_alu_lit(MXALU_ADD, MXSTA_ALL, 8'hFF, 8'h01,
                         8'h00, 1'b0, 1'b0, 1'b1, 1'b1, 1'b1);
            // C=1, DC=1, Z=1, N=0, OV=0

            // Do operation with C mask: ADD 0x01 to WREG=0x00
            set_wreg(8'h00);
            instr_mem[0] = build_alu_lit(MXALU_ADD, MXSTA_C, 8'h01);
            instr_mem[1] = 8'h01;
            run_cycles(4);

            // Expected: C=0 (updated), others unchanged
            exp_C = 1'b0;

            verify_all_flags();
            $display("PASS: status_c");
        end
    endtask

    // Test: status_write - Write directly to STATUS register
    task automatic test_status_write;
        begin
            $display("Test: status_write - Direct write to STATUS");
            init_test();

            // Write 0x1F to STATUS (all flags set)
            set_wreg(8'h1F); // N=0, OV=0, Z=1, DC=1, C=1 (bits: 4=N, 3=OV, 2=Z, 1=DC, 0=C)
            // Actually STATUS bit layout: bit4=N, bit3=OV, bit2=Z, bit1=DC, bit0=C
            // 0x1F = 0001_1111 -> N=0, OV=0, Z=1, DC=1, C=1? Wait, bit4=1? No.
            // 0x1F = 00011111: bit4=1 (N=1), bit3=1 (OV=1), bit2=1 (Z=1), bit1=1 (DC=1), bit0=1 (C=1)
            // Let's use 0x1F to set all flags
            set_file_reg(aSTATUS, 8'h1F);
            exp_N  = 1'b1;
            exp_OV = 1'b1;
            exp_Z  = 1'b1;
            exp_DC = 1'b1;
            exp_C  = 1'b1;

            verify_all_flags();

            // Write 0x00 to STATUS (all flags cleared)
            set_file_reg(aSTATUS, 8'h00);
            exp_N  = 1'b0;
            exp_OV = 1'b0;
            exp_Z  = 1'b0;
            exp_DC = 1'b0;
            exp_C  = 1'b0;

            verify_all_flags();

            // Write 0x10 to STATUS (only N set)
            set_file_reg(aSTATUS, 8'h10);
            exp_N  = 1'b1;
            exp_OV = 1'b0;
            exp_Z  = 1'b0;
            exp_DC = 1'b0;
            exp_C  = 1'b0;

            verify_all_flags();

            $display("PASS: status_write");
        end
    endtask

    // Test: status_restore - Flags restored from saved context on RETFIE
    task automatic test_status_restore;
        begin
            $display("Test: status_restore - Flags restored on RETFIE");
            init_test();

            // Set up initial flags
            set_file_reg(aSTATUS, 8'h00);
            exp_N  = 1'b0;
            exp_OV = 1'b0;
            exp_Z  = 1'b0;
            exp_DC = 1'b0;
            exp_C  = 1'b0;

            // Set up stack pointer to 0 (empty)
            set_file_reg(aSTKPTR, 8'h00);

            // Set up TOS with a return address and STATUS value
            // The stack stores PC and STATUS on interrupt
            // We need to simulate an interrupt entry and then return

            // First, let's set up a normal operation to establish flags
            test_alu_lit(MXALU_ADD, MXSTA_ALL, 8'hFF, 8'h01,
                         8'h00, 1'b0, 1'b0, 1'b1, 1'b1, 1'b1);
            // C=1, DC=1, Z=1, N=0, OV=0

            // Now trigger an interrupt by asserting int_i
            // But we need to set up the interrupt vector first
            // Interrupt vector is typically at 0x0008 (high) or 0x0018 (low)
            // Let's set up a simple ISR that just returns

            // Set up ISR at high priority vector (0x0008)
            instr_mem[4] = build_retfie(); // RETFIE at 0x0008 (word address 4)

            // Enable interrupts
            inte_i = 2'b11;

            // Set up initial PC to be executing normal code
            // We'll use a loop that does nothing
            instr_mem[0] = build_goto();
            instr_mem[1] = 16'h0000;
            instr_mem[2] = 16'h0000;

            // Run for a few cycles to establish normal operation
            run_cycles(10);

            // Now trigger interrupt
            int_i = 2'b01; // High priority interrupt
            run_cycles(20);

            // After RETFIE, flags should be restored to pre-interrupt state
            // The DUT saves STATUS on interrupt entry and restores on RETFIE
            // Expected flags after return: C=1, DC=1, Z=1, N=0, OV=0
            exp_C  = 1'b1;
            exp_DC = 1'b1;
            exp_Z  = 1'b1;
            exp_N  = 1'b0;
            exp_OV = 1'b0;

            verify_all_flags();

            int_i = 2'b00;
            $display("PASS: status_restore");
        end
    endtask

    // Test: all_flags_wn_0 - N flag write 0
    task automatic test_all_flags_wn_0;
        begin
            $display("Test: all_flags_wn_0 - N flag write 0");
            init_test();

            // Set all flags to 1
            set_file_reg(aSTATUS, 8'h1F);
            exp_N  = 1'b1;
            exp_OV = 1'b1;
            exp_Z  = 1'b1;
            exp_DC = 1'b1;
            exp_C  = 1'b1;

            // Write 0 to N bit (bit 4)
            set_file_reg(aSTATUS, 8'h0F); // Clear bit 4
            exp_N = 1'b0;

            verify_all_flags();
            $display("PASS: all_flags_wn_0");
        end
    endtask

    // Test: all_flags_wn_1 - N flag write 1
    task automatic test_all_flags_wn_1;
        begin
            $display("Test: all_flags_wn_1 - N flag write 1");
            init_test();

            // Set all flags to 0
            set_file_reg(aSTATUS, 8'h00);
            exp_N  = 1'b0;
            exp_OV = 1'b0;
            exp_Z  = 1'b0;
            exp_DC = 1'b0;
            exp_C  = 1'b0;

            // Write 1 to N bit
            set_file_reg(aSTATUS, 8'h10);
            exp_N = 1'b1;

            verify_all_flags();
            $display("PASS: all_flags_wn_1");
        end
    endtask

    // Test: all_flags_wov_0 - OV flag write 0
    task automatic test_all_flags_wov_0;
        begin
            $display("Test: all_flags_wov_0 - OV flag write 0");
            init_test();

            set_file_reg(aSTATUS, 8'h1F);
            exp_N  = 1'b1;
            exp_OV = 1'b1;
            exp_Z  = 1'b1;
            exp_DC = 1'b1;
            exp_C  = 1'b1;

            set_file_reg(aSTATUS, 8'h17); // Clear bit 3
            exp_OV = 1'b0;

            verify_all_flags();
            $display("PASS: all_flags_wov_0");
        end
    endtask

    // Test: all_flags_wov_1 - OV flag write 1
    task automatic test_all_flags_wov_1;
        begin
            $display("Test: all_flags_wov_1 - OV flag write 1");
            init_test();

            set_file_reg(aSTATUS, 8'h00);
            exp_N  = 1'b0;
            exp_OV = 1'b0;
            exp_Z  = 1'b0;
            exp_DC = 1'b0;
            exp_C  = 1'b0;

            set_file_reg(aSTATUS, 8'h08);
            exp_OV = 1'b1;

            verify_all_flags();
            $display("PASS: all_flags_wov_1");
        end
    endtask

    // Test: all_flags_wz_0 - Z flag write 0
    task automatic test_all_flags_wz_0;
        begin
            $display("Test: all_flags_wz_0 - Z flag write 0");
            init_test();

            set_file_reg(aSTATUS, 8'h1F);
            exp_N  = 1'b1;
            exp_OV = 1'b1;
            exp_Z  = 1'b1;
            exp_DC = 1'b1;
            exp_C  = 1'b1;

            set_file_reg(aSTATUS, 8'h1B); // Clear bit 2
            exp_Z = 1'b0;

            verify_all_flags();
            $display("PASS: all_flags_wz_0");
        end
    endtask

    // Test: all_flags_wz_1 - Z flag write 1
    task automatic test_all_flags_wz_1;
        begin
            $display("Test: all_flags_wz_1 - Z flag write 1");
            init_test();

            set_file_reg(aSTATUS, 8'h00);
            exp_N  = 1'b0;
            exp_OV = 1'b0;
            exp_Z  = 1'b0;
            exp_DC = 1'b0;
            exp_C  = 1'b0;

            set_file_reg(aSTATUS, 8'h04);
            exp_Z = 1'b1;

            verify_all_flags();
            $display("PASS: all_flags_wz_1");
        end
    endtask

    // Test: all_flags_wdc_0 - DC flag write 0
    task automatic test_all_flags_wdc_0;
        begin
            $display("Test: all_flags_wdc_0 - DC flag write 0");
            init_test();

            set_file_reg(aSTATUS, 8'h1F);
            exp_N  = 1'b1;
            exp_OV = 1'b1;
            exp_Z  = 1'b1;
            exp_DC = 1'b1;
            exp_C  = 1'b1;

            set_file_reg(aSTATUS, 8'h1D); // Clear bit 1
            exp_DC = 1'b0;

            verify_all_flags();
            $display("PASS: all_flags_wdc_0");
        end
    endtask

    // Test: all_flags_wdc_1 - DC flag write 1
    task automatic test_all_flags_wdc_1;
        begin
            $display("Test: all_flags_wdc_1 - DC flag write 1");
            init_test();

            set_file_reg(aSTATUS, 8'h00);
            exp_N  = 1'b0;
            exp_OV = 1'b0;
            exp_Z  = 1'b0;
            exp_DC = 1'b0;
            exp_C  = 1'b0;

            set_file_reg(aSTATUS, 8'h02);
            exp_DC = 1'b1;

            verify_all_flags();
            $display("PASS: all_flags_wdc_1");
        end
    endtask

    // Test: all_flags_wc_0 - C flag write 0
    task automatic test_all_flags_wc_0;
        begin
            $display("Test: all_flags_wc_0 - C flag write 0");
            init_test();

            set_file_reg(aSTATUS, 8'h1F);
            exp_N  = 1'b1;
            exp_OV = 1'b1;
            exp_Z  = 1'b1;
            exp_DC = 1'b1;
            exp_C  = 1'b1;

            set_file_reg(aSTATUS, 8'h1E); // Clear bit 0
            exp_C = 1'b0;

            verify_all_flags();
            $display("PASS: all_flags_wc_0");
        end
    endtask

    // Test: all_flags_wc_1 - C flag write 1
    task automatic test_all_flags_wc_1;
        begin
            $display("Test: all_flags_wc_1 - C flag write 1");
            init_test();

            set_file_reg(aSTATUS, 8'h00);
            exp_N  = 1'b0;
            exp_OV = 1'b0;
            exp_Z  = 1'b0;
            exp_DC = 1'b0;
            exp_C  = 1'b0;

            set_file_reg(aSTATUS, 8'h01);
            exp_C = 1'b1;

            verify_all_flags();
            $display("PASS: all_flags_wc_1");
        end
    endtask

    // ====================================================================
    // Main test sequence
    // ====================================================================
    initial begin
        $display("Starting REQ_STATUS_FLAGS tests...");

        // Run all test scenarios
        test_status_all();
        test_status_czn();
        test_status_zn();
        test_status_z();
        test_status_c();
        test_status_write();
        test_status_restore();
        test_all_flags_wn_0();
        test_all_flags_wn_1();
        test_all_flags_wov_0();
        test_all_flags_wov_1();
        test_all_flags_wz_0();
        test_all_flags_wz_1();
        test_all_flags_wdc_0();
        test_all_flags_wdc_1();
        test_all_flags_wc_0();
        test_all_flags_wc_1();

        $display("PASS: [REQ_STATUS_FLAGS]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_STATUS_FLAGS] Timeout - simulation did not complete");
    end

endmodule
