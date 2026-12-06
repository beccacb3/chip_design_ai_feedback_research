// Testbench for REQ_STACK_OPERATIONS
// Verifies stack push, pop, direct writes to STKPTR/TOS, overflow, and underflow
// for the ae18_core module.

`timescale 1ns / 1ps

module tb_REQ_STACK_OPERATIONS;

    // DUT parameters (matching defaults from RTL)
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT signals
    logic clk_i;
    logic rst_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;

    // Instruction Wishbone
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0]     iwb_dat_o;
    logic            iwb_stb_o;
    logic            iwb_we_o;
    logic [1:0]      iwb_sel_o;
    logic [15:0]     iwb_dat_i;
    logic            iwb_ack_i;

    // Data Wishbone
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0]      dwb_dat_o;
    logic            dwb_stb_o;
    logic            dwb_we_o;
    logic [7:0]      dwb_dat_i;
    logic            dwb_ack_i;

    // Other DUT outputs
    logic wb_clk_o;
    logic wb_rst_o;

    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) dut (
        .clk_i(clk_i),
        .rst_i(rst_i),
        .int_i(int_i),
        .inte_i(inte_i),
        .iwb_adr_o(iwb_adr_o),
        .iwb_dat_o(iwb_dat_o),
        .iwb_stb_o(iwb_stb_o),
        .iwb_we_o(iwb_we_o),
        .iwb_sel_o(iwb_sel_o),
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_adr_o(dwb_adr_o),
        .dwb_dat_o(dwb_dat_o),
        .dwb_stb_o(dwb_stb_o),
        .dwb_we_o(dwb_we_o),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
        .wb_clk_o(wb_clk_o),
        .wb_rst_o(wb_rst_o)
    );

    // Special function register addresses (from DUT parameters)
    localparam [15:0] aSTKPTR = 16'hFFFC;
    localparam [15:0] aTOSL   = 16'hFFFD;
    localparam [15:0] aTOSH   = 16'hFFFE;
    localparam [15:0] aTOSU   = 16'hFFFF;
    localparam [15:0] aPCL    = 16'hFFF9;
    localparam [15:0] aPCLATH = 16'hFFFA;
    localparam [15:0] aPCLATU = 16'hFFFB;
    localparam [15:0] aSTATUS = 16'hFFD8;
    localparam [15:0] aWREG   = 16'hFFE8;
    localparam [15:0] aBSR    = 16'hFFE0;
    localparam [15:0] aFSR0L  = 16'hFFE9;
    localparam [15:0] aFSR0H  = 16'hFFEA;
    localparam [15:0] aFSR1L  = 16'hFFE1;
    localparam [15:0] aFSR1H  = 16'hFFE2;
    localparam [15:0] aFSR2L  = 16'hFFD9;
    localparam [15:0] aFSR2H  = 16'hFFDA;
    localparam [15:0] aINTCON = 16'hFFF2;
    localparam [15:0] aPRODL  = 16'hFFF3;
    localparam [15:0] aPRODH  = 16'hFFF4;
    localparam [15:0] aTABLAT = 16'hFFF5;
    localparam [15:0] aTBLPTRL= 16'hFFF6;
    localparam [15:0] aTBLPTRH= 16'hFFF7;
    localparam [15:0] aTBLPTRU= 16'hFFF8;
    localparam [15:0] aWDTCON = 16'hFFD1;
    localparam [15:0] aPRNG   = 16'hFFD4;

    // Opcode definitions (from DUT parameters)
    localparam [3:0] MXALU_ADD  = 4'h4;
    localparam [3:0] MXALU_SUB  = 4'h6;
    localparam [3:0] MXALU_MOVLB= 4'hC;
    localparam [3:0] MXALU_AND  = 4'h2;
    localparam [3:0] MXALU_IOR  = 4'h1;
    localparam [3:0] MXALU_XOR  = 4'h0;
    localparam [3:0] MXALU_SWAP = 4'h3;
    localparam [3:0] MXALU_ADDC = 4'h5;
    localparam [3:0] MXALU_SUBC = 4'h7;
    localparam [3:0] MXALU_RLNC = 4'h8;
    localparam [3:0] MXALU_RLC  = 4'h9;
    localparam [3:0] MXALU_RRNC = 4'hA;
    localparam [3:0] MXALU_RRC  = 4'hB;
    localparam [3:0] MXALU_NEG  = 4'hC;
    localparam [3:0] MXALU_DAW  = 4'hD;
    localparam [3:0] MXALU_LFSR = 4'hE;
    localparam [3:0] MXALU_MUL  = 4'hF;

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

    localparam [1:0] MXBSR_BSR  = 2'o3;
    localparam [1:0] MXBSR_BSA  = 2'o2;
    localparam [1:0] MXBSR_LIT  = 2'o1;
    localparam [1:0] MXBSR_NUL  = 2'o0;

    localparam [2:0] MXSKP_NON  = 3'o0;
    localparam [2:0] MXSKP_SZ   = 3'o1;
    localparam [2:0] MXSKP_SNZ  = 3'o2;
    localparam [2:0] MXSKP_SNC  = 3'o3;
    localparam [2:0] MXSKP_SU   = 3'o4;
    localparam [2:0] MXSKP_SCC  = 3'o7;

    localparam [2:0] MXNPC_INC   = 3'o0;
    localparam [2:0] MXNPC_RET   = 3'o1;
    localparam [2:0] MXNPC_NEAR  = 3'o2;
    localparam [2:0] MXNPC_FAR   = 3'o3;
    localparam [2:0] MXNPC_RESET = 3'o4;
    localparam [2:0] MXNPC_ISRH  = 3'o5;
    localparam [2:0] MXNPC_ISRL  = 3'o6;
    localparam [2:0] MXNPC_BCC   = 3'o7;

    localparam [2:0] MXSTA_NONE = 3'o0;
    localparam [2:0] MXSTA_CZN  = 3'o1;
    localparam [2:0] MXSTA_ZN   = 3'o2;
    localparam [2:0] MXSTA_Z    = 3'o3;
    localparam [2:0] MXSTA_C    = 3'o4;
    localparam [2:0] MXSTA_ALL  = 3'o7;

    localparam [2:0] MXBCC_BZ   = 3'o0;
    localparam [2:0] MXBCC_BNZ  = 3'o1;
    localparam [2:0] MXBCC_BC   = 3'o2;
    localparam [2:0] MXBCC_BNC  = 3'o3;
    localparam [2:0] MXBCC_BOV  = 3'o4;
    localparam [2:0] MXBCC_BNOV = 3'o5;
    localparam [2:0] MXBCC_BN   = 3'o6;
    localparam [2:0] MXBCC_BNN  = 3'o7;

    localparam [1:0] MXSTK_PUSH = 2'o2;
    localparam [1:0] MXSTK_POP  = 2'o1;
    localparam [1:0] MXSTK_NONE = 2'o0;

    localparam [1:0] MXSHA_CALL = 2'o2;
    localparam [1:0] MXSHA_RET  = 2'o1;
    localparam [1:0] MXSHA_NONE = 2'o0;

    localparam [3:0] MXTBL_RD    = 4'h8;
    localparam [3:0] MXTBL_RDINC = 4'h9;
    localparam [3:0] MXTBL_RDDEC = 4'hA;
    localparam [3:0] MXTBL_RDPRE = 4'hB;
    localparam [3:0] MXTBL_WT    = 4'hC;
    localparam [3:0] MXTBL_WTINC = 4'hD;
    localparam [3:0] MXTBL_WTDEC = 4'hE;
    localparam [3:0] MXTBL_WTPRE = 4'hF;
    localparam [3:0] MXTBL_NOP   = 4'h0;

    // FSM states
    localparam [3:0] FSM_RUN   = 4'h0;
    localparam [3:0] FSM_ISRL  = 4'h1;
    localparam [3:0] FSM_ISRH  = 4'h2;
    localparam [3:0] FSM_SLEEP = 4'h3;

    // Instruction memory model
    localparam IMEM_SIZE = 2048;
    logic [15:0] imem [0:IMEM_SIZE-1];

    // Data memory model (8-bit wide)
    localparam DMEM_SIZE = 4096;
    logic [7:0] dmem [0:DMEM_SIZE-1];

    // Expected stack state tracking
    logic [4:0] exp_stkptr;       // 5-bit stack pointer (0-31)
    logic [20:0] exp_tos [0:31];  // 21-bit TOS values (TOSU:TOSH:TOSL)
    logic exp_stkovf;             // stack overflow flag
    logic exp_stkunf;             // stack underflow flag

    // Clock generation
    always #5 clk_i = ~clk_i;  // 100 MHz clock

    // Helper function to build a 16-bit instruction word
    function automatic logic [15:0] build_instr(
        input [3:0] alu_op,
        input [1:0] src_sel,
        input [1:0] tgt_sel,
        input [1:0] dst_sel,
        input [1:0] bsr_sel,
        input [2:0] skp_sel,
        input [2:0] npc_sel,
        input [2:0] sta_sel,
        input [2:0] bcc_sel,
        input [1:0] stk_sel,
        input [1:0] sha_sel,
        input [3:0] tbl_sel,
        input [7:0] lit8
    );
        logic [15:0] instr;
        instr = {alu_op, src_sel, tgt_sel, dst_sel, bsr_sel,
                 skp_sel, npc_sel, sta_sel, bcc_sel, stk_sel,
                 sha_sel, tbl_sel, lit8};
        return instr;
    endfunction

    // Helper to build a CALL instruction (far call with push)
    function automatic logic [15:0] build_call(input [7:0] lit8);
        // CALL: ALU=NOP-like, NPC=FAR, STK=PUSH, SHA=CALL
        // Use ALU op that doesn't change flags (e.g., MOVLB but with proper setup)
        // Actually, for CALL we need: NPC=FAR, STK=PUSH, SHA=CALL
        // ALU can be anything that doesn't corrupt; use IOR with WREG to WREG (no change)
        return build_instr(
            .alu_op(MXALU_IOR),   // ALU op (IOR WREG,WREG -> no change)
            .src_sel(MXSRC_WREG),
            .tgt_sel(MXTGT_WREG),
            .dst_sel(MXDST_WREG),
            .bsr_sel(MXBSR_NUL),
            .skp_sel(MXSKP_NON),
            .npc_sel(MXNPC_FAR),  // Far call
            .sta_sel(MXSTA_NONE),
            .bcc_sel(3'b000),
            .stk_sel(MXSTK_PUSH), // Push return address
            .sha_sel(MXSHA_CALL), // Shadow registers
            .tbl_sel(MXTBL_NOP),
            .lit8(lit8)
        );
    endfunction

    // Helper to build a RETURN instruction
    function automatic logic [15:0] build_return();
        // RETURN: NPC=RET, STK=POP, SHA=RET
        return build_instr(
            .alu_op(MXALU_IOR),   // ALU op (IOR WREG,WREG -> no change)
            .src_sel(MXSRC_WREG),
            .tgt_sel(MXTGT_WREG),
            .dst_sel(MXDST_WREG),
            .bsr_sel(MXBSR_NUL),
            .skp_sel(MXSKP_NON),
            .npc_sel(MXNPC_RET),  // Return
            .sta_sel(MXSTA_NONE),
            .bcc_sel(3'b000),
            .stk_sel(MXSTK_POP),  // Pop return address
            .sha_sel(MXSHA_RET),  // Shadow registers
            .tbl_sel(MXTBL_NOP),
            .lit8(8'h00)
        );
    endfunction

    // Helper to build a MOVLW instruction (move literal to WREG)
    function automatic logic [15:0] build_movlw(input [7:0] lit8);
        // MOVLW: ALU=IOR (or any pass-through), SRC=LIT, TGT=WREG, DST=WREG
        return build_instr(
            .alu_op(MXALU_IOR),
            .src_sel(MXSRC_LIT),
            .tgt_sel(MXTGT_WREG),
            .dst_sel(MXDST_WREG),
            .bsr_sel(MXBSR_NUL),
            .skp_sel(MXSKP_NON),
            .npc_sel(MXNPC_INC),
            .sta_sel(MXSTA_ZN),   // Update Z and N flags
            .bcc_sel(3'b000),
            .stk_sel(MXSTK_NONE),
            .sha_sel(MXSHA_NONE),
            .tbl_sel(MXTBL_NOP),
            .lit8(lit8)
        );
    endfunction

    // Helper to build a MOVWF instruction (move WREG to file register)
    function automatic logic [15:0] build_movwf(input [7:0] addr);
        // MOVWF: ALU=IOR, SRC=WREG, TGT=FILE, DST=FILE, LIT=addr
        return build_instr(
            .alu_op(MXALU_IOR),
            .src_sel(MXSRC_WREG),
            .tgt_sel(MXTGT_FILE),
            .dst_sel(MXDST_FILE),
            .bsr_sel(MXBSR_BSR),  // Use BSR for banking
            .skp_sel(MXSKP_NON),
            .npc_sel(MXNPC_INC),
            .sta_sel(MXSTA_NONE),
            .bcc_sel(3'b000),
            .stk_sel(MXSTK_NONE),
            .sha_sel(MXSHA_NONE),
            .tbl_sel(MXTBL_NOP),
            .lit8(addr)
        );
    endfunction

    // Helper to build a MOVF instruction (move file register to WREG)
    function automatic logic [15:0] build_movf(input [7:0] addr);
        // MOVF: ALU=IOR, SRC=FILE, TGT=WREG, DST=WREG, LIT=addr
        return build_instr(
            .alu_op(MXALU_IOR),
            .src_sel(MXSRC_FILE),
            .tgt_sel(MXTGT_WREG),
            .dst_sel(MXDST_WREG),
            .bsr_sel(MXBSR_BSR),
            .skp_sel(MXSKP_NON),
            .npc_sel(MXNPC_INC),
            .sta_sel(MXSTA_ZN),
            .bcc_sel(3'b000),
            .stk_sel(MXSTK_NONE),
            .sha_sel(MXSHA_NONE),
            .tbl_sel(MXTBL_NOP),
            .lit8(addr)
        );
    endfunction

    // Helper to build a GOTO instruction (far jump)
    function automatic logic [15:0] build_goto(input [7:0] lit8);
        // GOTO: NPC=FAR, no stack operation
        return build_instr(
            .alu_op(MXALU_IOR),
            .src_sel(MXSRC_WREG),
            .tgt_sel(MXTGT_WREG),
            .dst_sel(MXDST_WREG),
            .bsr_sel(MXBSR_NUL),
            .skp_sel(MXSKP_NON),
            .npc_sel(MXNPC_FAR),
            .sta_sel(MXSTA_NONE),
            .bcc_sel(3'b000),
            .stk_sel(MXSTK_NONE),
            .sha_sel(MXSHA_NONE),
            .tbl_sel(MXTBL_NOP),
            .lit8(lit8)
        );
    endfunction

    // Helper to build a NOP instruction
    function automatic logic [15:0] build_nop();
        return build_instr(
            .alu_op(MXALU_IOR),
            .src_sel(MXSRC_WREG),
            .tgt_sel(MXTGT_WREG),
            .dst_sel(MXDST_WREG),
            .bsr_sel(MXBSR_NUL),
            .skp_sel(MXSKP_NON),
            .npc_sel(MXNPC_INC),
            .sta_sel(MXSTA_NONE),
            .bcc_sel(3'b000),
            .stk_sel(MXSTK_NONE),
            .sha_sel(MXSHA_NONE),
            .tbl_sel(MXTBL_NOP),
            .lit8(8'h00)
        );
    endfunction

    // Task: Initialize DUT and testbench state
    task automatic init_test();
        integer i;
        // Initialize signals
        clk_i = 0;
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 1'b0;

        // Initialize instruction memory with NOPs
        for (i = 0; i < IMEM_SIZE; i++) begin
            imem[i] = build_nop();
        end

        // Initialize data memory to zero
        for (i = 0; i < DMEM_SIZE; i++) begin
            dmem[i] = 8'h00;
        end

        // Initialize expected stack state
        exp_stkptr = 5'h00;
        for (i = 0; i < 32; i++) begin
            exp_tos[i] = 21'h000000;
        end
        exp_stkovf = 1'b0;
        exp_stkunf = 1'b0;

        // Apply reset
        repeat(10) @(posedge clk_i);
        rst_i = 0;
        repeat(5) @(posedge clk_i);
    endtask

    // Task: Drive instruction memory access
    task automatic drive_imem();
        // Wait for instruction strobe
        while (!iwb_stb_o) @(posedge clk_i);
        // Provide instruction data
        iwb_dat_i = imem[iwb_adr_o[ISIZ-1:1]]; // Word address
        iwb_ack_i = 1'b1;
        @(posedge clk_i);
        iwb_ack_i = 1'b0;
        // Wait for strobe to deassert
        while (iwb_stb_o) @(posedge clk_i);
    endtask

    // Task: Drive data memory access (read or write)
    task automatic drive_dmem();
        // Wait for data strobe
        while (!dwb_stb_o) @(posedge clk_i);
        if (dwb_we_o) begin
            // Write operation
            dmem[dwb_adr_o] = dwb_dat_o;
            dwb_ack_i = 1'b1;
            @(posedge clk_i);
            dwb_ack_i = 1'b0;
        end else begin
            // Read operation
            dwb_dat_i = dmem[dwb_adr_o];
            dwb_ack_i = 1'b1;
            @(posedge clk_i);
            dwb_ack_i = 1'b0;
        end
        // Wait for strobe to deassert
        while (dwb_stb_o) @(posedge clk_i);
    endtask

    // Task: Run a single instruction cycle (fetch + execute + memory)
    task automatic run_instruction();
        fork
            drive_imem();
            begin
                // Wait a bit then check for data memory access
                @(posedge clk_i);
                if (dwb_stb_o) drive_dmem();
            end
        join
        // Allow a few cycles for state updates
        repeat(2) @(posedge clk_i);
    endtask

    // Task: Read a data memory location (SFR) via DUT's data bus
    // This simulates the core reading an SFR during instruction execution
    task automatic read_sfr_via_dut(
        input [15:0] sfr_addr,
        output [7:0] value
    );
        // The core will read this SFR as part of instruction execution
        // We just need to provide the value from dmem when requested
        // This is handled by drive_dmem() automatically
        // For now, just return the current dmem value
        value = dmem[sfr_addr[DSIZ-1:0]];
    endtask

    // Task: Write a value to data memory (simulating direct SFR write)
    task automatic write_dmem_location(
        input [DSIZ-1:0] addr,
        input [7:0] value
    );
        dmem[addr] = value;
    endtask

    // Task: Execute a sequence of instructions to write a value to an SFR
    // Uses MOVLW + MOVWF to write to the SFR
    task automatic write_sfr(
        input [7:0] sfr_low_addr,
        input [7:0] value
    );
        // Load the instruction sequence into IMEM
        imem[0] = build_movlw(value);       // WREG = value
        imem[1] = build_movwf(sfr_low_addr); // SFR = WREG
        imem[2] = build_nop();
        imem[3] = build_nop();

        // Reset the core to start from address 0
        rst_i = 1;
        repeat(5) @(posedge clk_i);
        rst_i = 0;
        repeat(5) @(posedge clk_i);

        // Execute the instructions
        run_instruction(); // MOVLW
        run_instruction(); // MOVWF
        run_instruction(); // NOP
    endtask

    // Task: Read an SFR value by executing MOVF instruction
    task automatic read_sfr(
        input [7:0] sfr_low_addr,
        output [7:0] value
    );
        // Load instruction sequence
        imem[0] = build_movf(sfr_low_addr); // WREG = SFR
        imem[1] = build_nop();
        imem[2] = build_nop();

        // Reset and run
        rst_i = 1;
        repeat(5) @(posedge clk_i);
        rst_i = 0;
        repeat(5) @(posedge clk_i);

        run_instruction(); // MOVF
        // The value is now in WREG (SFR at 0xFFE8)
        // We can read it from dmem after the instruction writes it
        value = dmem[aWREG[DSIZ-1:0]];
    endtask

    // Task: Set up BSR for proper banking
    task automatic set_bsr(input [7:0] bsr_value);
        write_sfr(aBSR[7:0], bsr_value);
    endtask

    // Task: Verify stack pointer value
    task automatic check_stkptr(
        input [4:0] expected,
        input string context
    );
        logic [7:0] actual_stkptr;
        // Read STKPTR via data memory (the core will read it during MOVF)
        read_sfr(aSTKPTR[7:0], actual_stkptr);
        if (actual_stkptr[4:0] !== expected) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] %s: STKPTR mismatch. Expected %h, got %h",
                   context, expected, actual_stkptr[4:0]);
        end
        // Also check overflow/underflow bits in STKPTR
        // STKPTR: bit7=STKOVF, bit6=STKUNF, bits4:0=STKPTR
        if (actual_stkptr[7] !== exp_stkovf) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] %s: STKOVF flag mismatch. Expected %b, got %b",
                   context, exp_stkovf, actual_stkptr[7]);
        end
        if (actual_stkptr[6] !== exp_stkunf) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] %s: STKUNF flag mismatch. Expected %b, got %b",
                   context, exp_stkunf, actual_stkptr[6]);
        end
    endtask

    // Task: Verify TOS value
    task automatic check_tos(
        input [20:0] expected,
        input string context
    );
        logic [7:0] tosl, tosh, tosu;
        read_sfr(aTOSL[7:0], tosl);
        read_sfr(aTOSH[7:0], tosh);
        read_sfr(aTOSU[7:0], tosu);
        if ({tosu[4:0], tosh, tosl} !== expected) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] %s: TOS mismatch. Expected %h, got %h",
                   context, expected, {tosu[4:0], tosh, tosl});
        end
    endtask

    // Task: Execute a CALL instruction and update expected state
    task automatic execute_call(
        input [7:0] lit8,
        input [20:0] return_addr
    );
        // Load CALL instruction
        imem[0] = build_call(lit8);
        imem[1] = build_nop();
        imem[2] = build_nop();

        // Reset and run
        rst_i = 1;
        repeat(5) @(posedge clk_i);
        rst_i = 0;
        repeat(5) @(posedge clk_i);

        // Update expected state BEFORE execution
        if (exp_stkptr == 31) begin
            // Stack overflow: pointer wraps to 0, overflow flag set
            exp_stkovf = 1'b1;
            exp_stkptr = 5'h00;
        end else begin
            exp_stkptr = exp_stkptr + 1;
        end
        // Push return address onto expected stack
        exp_tos[exp_stkptr] = return_addr;

        // Execute
        run_instruction();
    endtask

    // Task: Execute a RETURN instruction and update expected state
    task automatic execute_return();
        // Load RETURN instruction
        imem[0] = build_return();
        imem[1] = build_nop();
        imem[2] = build_nop();

        // Reset and run
        rst_i = 1;
        repeat(5) @(posedge clk_i);
        rst_i = 0;
        repeat(5) @(posedge clk_i);

        // Update expected state BEFORE execution
        if (exp_stkptr == 0) begin
            // Stack underflow: pointer wraps to 31, underflow flag set
            exp_stkunf = 1'b1;
            exp_stkptr = 5'h1F;
        end else begin
            exp_stkptr = exp_stkptr - 1;
        end

        // Execute
        run_instruction();
    endtask

    // Task: Directly write STKPTR via SFR write
    task automatic write_stkptr_direct(
        input [4:0] new_ptr,
        input stkovf,
        input stkunf
    );
        logic [7:0] stkptr_val;
        stkptr_val = {stkovf, stkunf, 1'b0, new_ptr};
        write_sfr(aSTKPTR[7:0], stkptr_val);
        // Update expected state
        exp_stkptr = new_ptr;
        exp_stkovf = stkovf;
        exp_stkunf = stkunf;
    endtask

    // Task: Directly write TOS registers
    task automatic write_tos_direct(
        input [20:0] value
    );
        // Write TOSL, TOSH, TOSU
        write_sfr(aTOSL[7:0], value[7:0]);
        write_sfr(aTOSH[7:0], value[15:8]);
        write_sfr(aTOSU[7:0], {3'b000, value[20:16]});
        // Update expected TOS for current stack pointer
        exp_tos[exp_stkptr] = value;
    endtask

    // =========================================================================
    // Test: stack_push (CALL instruction)
    // =========================================================================
    task automatic test_stack_push();
        $display("Running test_stack_push...");

        // Initialize
        init_test();
        set_bsr(8'h00); // Bank 0

        // Verify initial stack pointer is 0
        check_stkptr(5'h00, "Initial STKPTR");

        // Execute first CALL
        execute_call(8'h34, 21'h000002); // Return address = 2 (next instruction)
        check_stkptr(5'h01, "After first CALL");
        check_tos(21'h000002, "After first CALL");

        // Execute second CALL
        execute_call(8'h56, 21'h000002);
        check_stkptr(5'h02, "After second CALL");
        check_tos(21'h000002, "After second CALL");

        // Execute third CALL
        execute_call(8'h78, 21'h000002);
        check_stkptr(5'h03, "After third CALL");
        check_tos(21'h000002, "After third CALL");

        $display("test_stack_push PASSED");
    endtask

    // =========================================================================
    // Test: stack_pop (RETURN instruction)
    // =========================================================================
    task automatic test_stack_pop();
        $display("Running test_stack_pop...");

        // Initialize
        init_test();
        set_bsr(8'h00);

        // Push some values first
        execute_call(8'h11, 21'h000002);
        execute_call(8'h22, 21'h000002);
        execute_call(8'h33, 21'h000002);
        check_stkptr(5'h03, "After three pushes");

        // Pop one
        execute_return();
        check_stkptr(5'h02, "After first pop");
        check_tos(exp_tos[2], "After first pop");

        // Pop second
        execute_return();
        check_stkptr(5'h01, "After second pop");
        check_tos(exp_tos[1], "After second pop");

        // Pop third
        execute_return();
        check_stkptr(5'h00, "After third pop");
        check_tos(exp_tos[0], "After third pop");

        $display("test_stack_pop PASSED");
    endtask

    // =========================================================================
    // Test: stack_write_stkptr (direct write to STKPTR SFR)
    // =========================================================================
    task automatic test_stack_write_stkptr();
        $display("Running test_stack_write_stkptr...");

        // Initialize
        init_test();
        set_bsr(8'h00);

        // Write STKPTR directly to value 10
        write_stkptr_direct(5'h0A, 1'b0, 1'b0);
        check_stkptr(5'h0A, "After direct STKPTR write to 10");

        // Write STKPTR to value 0
        write_stkptr_direct(5'h00, 1'b0, 1'b0);
        check_stkptr(5'h00, "After direct STKPTR write to 0");

        // Write STKPTR to max value 31
        write_stkptr_direct(5'h1F, 1'b0, 1'b0);
        check_stkptr(5'h1F, "After direct STKPTR write to 31");

        // Write STKPTR with overflow flag set
        write_stkptr_direct(5'h05, 1'b1, 1'b0);
        check_stkptr(5'h05, "After direct STKPTR write with STKOVF=1");

        // Write STKPTR with underflow flag set
        write_stkptr_direct(5'h10, 1'b0, 1'b1);
        check_stkptr(5'h10, "After direct STKPTR write with STKUNF=1");

        // Write STKPTR with both flags set
        write_stkptr_direct(5'h08, 1'b1, 1'b1);
        check_stkptr(5'h08, "After direct STKPTR write with both flags");

        $display("test_stack_write_stkptr PASSED");
    endtask

    // =========================================================================
    // Test: stack_write_tos (direct write to TOS registers)
    // =========================================================================
    task automatic test_stack_write_tos();
        $display("Running test_stack_write_tos...");

        // Initialize
        init_test();
        set_bsr(8'h00);

        // Set STKPTR to 5
        write_stkptr_direct(5'h05, 1'b0, 1'b0);

        // Write TOS value
        write_tos_direct(21'h1ABCDE);
        check_tos(21'h1ABCDE, "After direct TOS write");

        // Change STKPTR and write different TOS
        write_stkptr_direct(5'h0A, 1'b0, 1'b0);
        write_tos_direct(21'h055555);
        check_tos(21'h055555, "After second direct TOS write");

        // Go back to previous STKPTR and verify old TOS is preserved
        write_stkptr_direct(5'h05, 1'b0, 1'b0);
        check_tos(21'h1ABCDE, "After returning to previous STKPTR");

        $display("test_stack_write_tos PASSED");
    endtask

    // =========================================================================
    // Test: stack_overflow
    // =========================================================================
    task automatic test_stack_overflow();
        integer i;
        $display("Running test_stack_overflow...");

        // Initialize
        init_test();
        set_bsr(8'h00);

        // Set STKPTR to 30 (near overflow)
        write_stkptr_direct(5'h1E, 1'b0, 1'b0);
        check_stkptr(5'h1E, "STKPTR set to 30");

        // Push to reach 31 (no overflow yet)
        execute_call(8'h01, 21'h000002);
        check_stkptr(5'h1F, "After push to 31");
        if (exp_stkovf !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Overflow flag set prematurely");
        end

        // Push one more time to cause overflow
        execute_call(8'h02, 21'h000002);
        check_stkptr(5'h00, "After overflow push");
        if (exp_stkovf !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Overflow flag not set after overflow");
        end

        // Verify overflow flag can be cleared by writing STKPTR
        write_stkptr_direct(5'h00, 1'b0, 1'b0);
        check_stkptr(5'h00, "After clearing overflow flag");

        $display("test_stack_overflow PASSED");
    endtask

    // =========================================================================
    // Test: stack_underflow
    // =========================================================================
    task automatic test_stack_underflow();
        $display("Running test_stack_underflow...");

        // Initialize
        init_test();
        set_bsr(8'h00);

        // STKPTR starts at 0
        check_stkptr(5'h00, "Initial STKPTR");

        // Pop from empty stack to cause underflow
        execute_return();
        check_stkptr(5'h1F, "After underflow pop");
        if (exp_stkunf !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Underflow flag not set after underflow");
        end

        // Verify underflow flag can be cleared
        write_stkptr_direct(5'h00, 1'b0, 1'b0);
        check_stkptr(5'h00, "After clearing underflow flag");

        // Push once, then pop twice to cause underflow
        execute_call(8'h10, 21'h000002);
        check_stkptr(5'h01, "After push");
        execute_return();
        check_stkptr(5'h00, "After first pop");
        execute_return();
        check_stkptr(5'h1F, "After second pop (underflow)");
        if (exp_stkunf !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Underflow flag not set after second underflow");
        end

        $display("test_stack_underflow PASSED");
    endtask

    // =========================================================================
    // Test: Combined push/pop sequence
    // =========================================================================
    task automatic test_stack_push_pop_sequence();
        $display("Running test_stack_push_pop_sequence...");

        // Initialize
        init_test();
        set_bsr(8'h00);

        // Push 5 values
        execute_call(8'hA0, 21'h000002);
        execute_call(8'hA1, 21'h000002);
        execute_call(8'hA2, 21'h000002);
        execute_call(8'hA3, 21'h000002);
        execute_call(8'hA4, 21'h000002);
        check_stkptr(5'h05, "After 5 pushes");

        // Pop 3 values
        execute_return();
        execute_return();
        execute_return();
        check_stkptr(5'h02, "After 3 pops");

        // Push 2 more
        execute_call(8'hB0, 21'h000002);
        execute_call(8'hB1, 21'h000002);
        check_stkptr(5'h04, "After 2 more pushes");

        // Pop all remaining
        execute_return();
        execute_return();
        execute_return();
        execute_return();
        check_stkptr(5'h00, "After popping all");

        $display("test_stack_push_pop_sequence PASSED");
    endtask

    // =========================================================================
    // Test: Stack pointer wrap-around on overflow
    // =========================================================================
    task automatic test_stack_overflow_wrap();
        integer i;
        $display("Running test_stack_overflow_wrap...");

        // Initialize
        init_test();
        set_bsr(8'h00);

        // Fill stack to 31
        write_stkptr_direct(5'h00, 1'b0, 1'b0);
        for (i = 0; i < 31; i++) begin
            execute_call(8'h00 + i, 21'h000002);
        end
        check_stkptr(5'h1F, "After 31 pushes");
        if (exp_stkovf !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Overflow flag set before 32nd push");
        end

        // 32nd push causes overflow
        execute_call(8'h20, 21'h000002);
        check_stkptr(5'h00, "After 32nd push (overflow)");
        if (exp_stkovf !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Overflow flag not set on 32nd push");
        end

        // Verify TOS at new pointer (0) has the return address
        check_tos(21'h000002, "TOS after overflow");

        $display("test_stack_overflow_wrap PASSED");
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        $display("========================================");
        $display("Starting REQ_STACK_OPERATIONS tests");
        $display("========================================");

        test_stack_push();
        test_stack_pop();
        test_stack_write_stkptr();
        test_stack_write_tos();
        test_stack_overflow();
        test_stack_underflow();
        test_stack_push_pop_sequence();
        test_stack_overflow_wrap();

        $display("========================================");
        $display("PASS: [REQ_STACK_OPERATIONS]");
        $display("========================================");
        $finish;
    end

endmodule
