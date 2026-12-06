// Testbench for REQ_INSTRUCTION_DECODE
// Verifies instruction decode logic of ae18_core
module tb_REQ_INSTRUCTION_DECODE;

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

    // DUT internal state parameters (from specification)
    localparam [2:0] FSM_RUN = 4'h0;
    localparam [1:0] FSM_Q0 = 2'h0;
    localparam [1:0] FSM_Q1 = 2'h1;
    localparam [1:0] FSM_Q2 = 2'h2;
    localparam [1:0] FSM_Q3 = 2'h3;

    // MXSRC parameters
    localparam [1:0] MXSRC_MASK = 2'h2;
    localparam [1:0] MXSRC_LIT  = 2'h3;
    localparam [1:0] MXSRC_WREG = 2'h0;
    localparam [1:0] MXSRC_FILE = 2'h1;

    // MXTGT parameters
    localparam [1:0] MXTGT_MASK = 2'h2;
    localparam [1:0] MXTGT_LIT  = 2'h3;
    localparam [1:0] MXTGT_WREG = 2'h0;
    localparam [1:0] MXTGT_FILE = 2'h1;

    // MXDST parameters
    localparam [1:0] MXDST_NULL = 2'h0;
    localparam [1:0] MXDST_EXT  = 2'h1;
    localparam [1:0] MXDST_WREG = 2'h2;
    localparam [1:0] MXDST_FILE = 2'h3;

    // MXALU parameters
    localparam [3:0] MXALU_XOR  = 4'h0;
    localparam [3:0] MXALU_IOR  = 4'h1;
    localparam [3:0] MXALU_AND  = 4'h2;
    localparam [3:0] MXALU_SWAP = 4'h3;
    localparam [3:0] MXALU_ADD  = 4'h4;
    localparam [3:0] MXALU_ADDC = 4'h5;
    localparam [3:0] MXALU_SUB  = 4'h6;
    localparam [3:0] MXALU_SUBC = 4'h7;
    localparam [3:0] MXALU_RLNC = 4'h8;
    localparam [3:0] MXALU_RLC  = 4'h9;
    localparam [3:0] MXALU_RRNC = 4'hA;
    localparam [3:0] MXALU_RRC  = 4'hB;
    localparam [3:0] MXALU_NEG  = 4'hC;
    localparam [3:0] MXALU_MOVLB = 4'hC;
    localparam [3:0] MXALU_DAW  = 4'hD;
    localparam [3:0] MXALU_LFSR = 4'hE;
    localparam [3:0] MXALU_MUL  = 4'hF;

    // MXBSR parameters
    localparam [1:0] MXBSR_BSR = 2'o3;
    localparam [1:0] MXBSR_BSA = 2'o2;
    localparam [1:0] MXBSR_LIT = 2'o1;
    localparam [1:0] MXBSR_NUL = 2'o0;

    // MXSKP parameters
    localparam [2:0] MXSKP_SZ  = 3'o1;
    localparam [2:0] MXSKP_SNZ = 3'o2;
    localparam [2:0] MXSKP_SNC = 3'o3;
    localparam [2:0] MXSKP_SU  = 3'o4;
    localparam [2:0] MXSKP_SCC = 3'o7;
    localparam [2:0] MXSKP_NON = 3'o0;

    // MXNPC parameters
    localparam [2:0] MXNPC_FAR   = 3'o3;
    localparam [2:0] MXNPC_NEAR  = 3'o2;
    localparam [2:0] MXNPC_BCC   = 3'o7;
    localparam [2:0] MXNPC_RET   = 3'o1;
    localparam [2:0] MXNPC_RESET = 3'o4;
    localparam [2:0] MXNPC_ISRH  = 3'o5;
    localparam [2:0] MXNPC_ISRL  = 3'o6;
    localparam [2:0] MXNPC_INC   = 3'o0;

    // MXSTA parameters
    localparam [2:0] MXSTA_ALL  = 3'o7;
    localparam [2:0] MXSTA_CZN  = 3'o1;
    localparam [2:0] MXSTA_ZN   = 3'o2;
    localparam [2:0] MXSTA_Z    = 3'o3;
    localparam [2:0] MXSTA_C    = 3'o4;
    localparam [2:0] MXSTA_NONE = 3'o0;

    // MXBCC parameters
    localparam [2:0] MXBCC_BZ   = 3'o0;
    localparam [2:0] MXBCC_BNZ  = 3'o1;
    localparam [2:0] MXBCC_BC   = 3'o2;
    localparam [2:0] MXBCC_BNC  = 3'o3;
    localparam [2:0] MXBCC_BOV  = 3'o4;
    localparam [2:0] MXBCC_BNOV = 3'o5;
    localparam [2:0] MXBCC_BN   = 3'o6;
    localparam [2:0] MXBCC_BNN  = 3'o7;

    // MXSTK parameters
    localparam [1:0] MXSTK_PUSH = 2'o2;
    localparam [1:0] MXSTK_POP  = 2'o1;
    localparam [1:0] MXSTK_NONE = 2'o0;

    // MXSHA parameters
    localparam [1:0] MXSHA_CALL = 2'o2;
    localparam [1:0] MXSHA_RET  = 2'o1;
    localparam [1:0] MXSHA_NONE = 2'o0;

    // MXTBL parameters
    localparam [3:0] MXTBL_RD     = 4'h8;
    localparam [3:0] MXTBL_RDINC  = 4'h9;
    localparam [3:0] MXTBL_RDDEC  = 4'hA;
    localparam [3:0] MXTBL_RDPRE  = 4'hB;
    localparam [3:0] MXTBL_WT     = 4'hC;
    localparam [3:0] MXTBL_WTINC  = 4'hD;
    localparam [3:0] MXTBL_WTDEC  = 4'hE;
    localparam [3:0] MXTBL_WTPRE  = 4'hF;
    localparam [3:0] MXTBL_NOP    = 4'h0;

    // Special addresses
    localparam [15:0] aWREG   = 16'hFFE8;
    localparam [15:0] aBSR    = 16'hFFE0;
    localparam [15:0] aSTATUS = 16'hFFD8;
    localparam [15:0] aPCL    = 16'hFFF9;
    localparam [15:0] aPCLATH = 16'hFFFA;
    localparam [15:0] aPCLATU = 16'hFFFB;
    localparam [15:0] aSTKPTR = 16'hFFFC;
    localparam [15:0] aTOSL   = 16'hFFFD;
    localparam [15:0] aTOSH   = 16'hFFFE;
    localparam [15:0] aTOSU   = 16'hFFFF;
    localparam [15:0] aTBLPTRL = 16'hFFF6;
    localparam [15:0] aTBLPTRH = 16'hFFF7;
    localparam [15:0] aTBLPTRU = 16'hFFF8;
    localparam [15:0] aTABLAT  = 16'hFFF5;
    localparam [15:0] aPRODL   = 16'hFFF3;
    localparam [15:0] aPRODH   = 16'hFFF4;

    // Clock generation
    localparam CLK_PERIOD = 10;
    initial clk_i = 0;
    always #(CLK_PERIOD/2) clk_i = ~clk_i;

    // Memory model for instruction bus
    logic [15:0] iwb_mem [0:1023];
    logic [19:0] iwb_addr_delayed;
    logic iwb_stb_delayed;

    // Data memory model
    logic [7:0] dwb_mem [0:4095];
    logic [11:0] dwb_addr_delayed;
    logic dwb_stb_delayed;
    logic dwb_we_delayed;

    // Task to initialize memory
    task automatic init_memory();
        integer i;
        for (i = 0; i < 1024; i++) iwb_mem[i] = 16'h0000;
        for (i = 0; i < 4096; i++) dwb_mem[i] = 8'h00;
    endtask

    // Instruction bus response
    always_ff @(posedge clk_i) begin
        iwb_addr_delayed <= iwb_adr_o;
        iwb_stb_delayed <= iwb_stb_o;
    end

    always_ff @(posedge clk_i) begin
        if (iwb_stb_delayed && !iwb_we_o) begin
            iwb_dat_i <= iwb_mem[iwb_addr_delayed[19:1]];
            iwb_ack_i <= 1'b1;
        end else begin
            iwb_dat_i <= 16'h0000;
            iwb_ack_i <= 1'b0;
        end
    end

    // Data bus response
    always_ff @(posedge clk_i) begin
        dwb_addr_delayed <= dwb_adr_o;
        dwb_stb_delayed <= dwb_stb_o;
        dwb_we_delayed <= dwb_we_o;
    end

    always_ff @(posedge clk_i) begin
        if (dwb_stb_delayed) begin
            if (dwb_we_delayed) begin
                dwb_mem[dwb_addr_delayed] <= dwb_dat_o;
                dwb_ack_i <= 1'b1;
                dwb_dat_i <= 8'h00;
            end else begin
                dwb_dat_i <= dwb_mem[dwb_addr_delayed];
                dwb_ack_i <= 1'b1;
            end
        end else begin
            dwb_ack_i <= 1'b0;
            dwb_dat_i <= 8'h00;
        end
    end

    // Reset task
    task automatic do_reset();
        rst_i <= 1'b1;
        int_i <= 2'b00;
        inte_i <= 2'b00;
        iwb_ack_i <= 1'b0;
        dwb_ack_i <= 1'b0;
        iwb_dat_i <= 16'h0000;
        dwb_dat_i <= 8'h00;
        repeat(5) @(posedge clk_i);
        rst_i <= 1'b0;
        repeat(2) @(posedge clk_i);
    endtask

    // Helper: load instruction into memory
    task automatic load_instruction(input [19:0] addr, input [15:0] instr);
        iwb_mem[addr[19:1]] = instr;
    endtask

    // Helper: load data into memory
    task automatic load_data(input [11:0] addr, input [7:0] data);
        dwb_mem[addr] = data;
    endtask

    // Helper: read data from memory
    function automatic [7:0] read_data(input [11:0] addr);
        return dwb_mem[addr];
    endfunction

    // Helper: wait for specific number of cycles
    task automatic wait_cycles(input int n);
        repeat(n) @(posedge clk_i);
    endtask

    // Helper: run until FSM reaches specific state and Q-phase
    // We'll just run cycles and check internal signals via hierarchical access
    task automatic run_to_decode_phase();
        // After reset, core will fetch and decode. We need to wait until
        // the instruction is latched into rMX* registers.
        // The decode happens in FSM_RUN, Q1 phase typically.
        // We'll wait enough cycles for the core to fetch and decode.
        wait_cycles(10);
    endtask

    // Check internal rMX* signals via hierarchical paths
    // Note: These paths depend on the actual RTL hierarchy.
    // We'll use the DUT instance name 'dut' to access internal signals.
    // The specification mentions rMX* registers. We'll probe them.

    // Task to verify decode results
    task automatic check_decode(
        input string test_name,
        input [1:0] exp_mxsrc,
        input [1:0] exp_mxtgt,
        input [1:0] exp_mxdst,
        input [3:0] exp_mxalu,
        input [1:0] exp_mxbsr,
        input [2:0] exp_mxskp,
        input [2:0] exp_mxnpc,
        input [2:0] exp_mxsta,
        input [2:0] exp_mxbcc,
        input [1:0] exp_mxstk,
        input [1:0] exp_mxsha,
        input [3:0] exp_mxtbl
    );
        // Wait for decode phase (Q1 in FSM_RUN)
        // We need to wait until the core is in the right state
        // The decode registers are updated during Q1 of FSM_RUN
        // We'll wait for the core to reach that state
        wait_cycles(5);

        // Check internal signals
        if (dut.rMXSRC !== exp_mxsrc)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s: rMXSRC mismatch. Expected %b, got %b",
                   test_name, exp_mxsrc, dut.rMXSRC);
        if (dut.rMXTGT !== exp_mxtgt)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s: rMXTGT mismatch. Expected %b, got %b",
                   test_name, exp_mxtgt, dut.rMXTGT);
        if (dut.rMXDST !== exp_mxdst)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s: rMXDST mismatch. Expected %b, got %b",
                   test_name, exp_mxdst, dut.rMXDST);
        if (dut.rMXALU !== exp_mxalu)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s: rMXALU mismatch. Expected %b, got %b",
                   test_name, exp_mxalu, dut.rMXALU);
        if (dut.rMXBSR !== exp_mxbsr)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s: rMXBSR mismatch. Expected %b, got %b",
                   test_name, exp_mxbsr, dut.rMXBSR);
        if (dut.rMXSKP !== exp_mxskp)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s: rMXSKP mismatch. Expected %b, got %b",
                   test_name, exp_mxskp, dut.rMXSKP);
        if (dut.rMXNPC !== exp_mxnpc)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s: rMXNPC mismatch. Expected %b, got %b",
                   test_name, exp_mxnpc, dut.rMXNPC);
        if (dut.rMXSTA !== exp_mxsta)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s: rMXSTA mismatch. Expected %b, got %b",
                   test_name, exp_mxsta, dut.rMXSTA);
        if (dut.rMXBCC !== exp_mxbcc)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s: rMXBCC mismatch. Expected %b, got %b",
                   test_name, exp_mxbcc, dut.rMXBCC);
        if (dut.rMXSTK !== exp_mxstk)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s: rMXSTK mismatch. Expected %b, got %b",
                   test_name, exp_mxstk, dut.rMXSTK);
        if (dut.rMXSHA !== exp_mxsha)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s: rMXSHA mismatch. Expected %b, got %b",
                   test_name, exp_mxsha, dut.rMXSHA);
        if (dut.rMXTBL !== exp_mxtbl)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s: rMXTBL mismatch. Expected %b, got %b",
                   test_name, exp_mxtbl, dut.rMXTBL);

        $display("PASS: %s decode check", test_name);
    endtask

    // Test: decode_alu_add
    task automatic test_decode_alu_add();
        // ADDLW instruction: opcode 0x0F with literal
        // Format: ADDLW k -> opcode: 1111 0000 kkkk kkkk (0xF0kk)
        // This is ADD literal to WREG
        // Expected decode:
        // MXSRC: WREG (source from WREG)
        // MXTGT: LIT (target is literal)
        // MXDST: WREG (destination is WREG)
        // MXALU: ADD
        // MXBSR: NUL
        // MXSKP: NON
        // MXNPC: INC
        // MXSTA: CZN (or ALL depending on implementation)
        // MXBCC: (don't care for non-branch)
        // MXSTK: NONE
        // MXSHA: NONE
        // MXTBL: NOP

        $display("Test: decode_alu_add");
        do_reset();
        init_memory();

        // Load ADDLW 0x55 instruction at address 0
        // ADDLW opcode: 0x0F << 8 | k => 0x0F55
        load_instruction(20'h00000, 16'h0F55);

        // Run to decode
        run_to_decode_phase();

        check_decode("decode_alu_add",
                     MXSRC_WREG,   // rMXSRC
                     MXTGT_LIT,    // rMXTGT
                     MXDST_WREG,   // rMXDST
                     MXALU_ADD,    // rMXALU
                     MXBSR_NUL,    // rMXBSR
                     MXSKP_NON,    // rMXSKP
                     MXNPC_INC,    // rMXNPC
                     MXSTA_CZN,    // rMXSTA (ADD updates C, Z, N)
                     MXBCC_BNN,    // rMXBCC (don't care)
                     MXSTK_NONE,   // rMXSTK
                     MXSHA_NONE,   // rMXSHA
                     MXTBL_NOP);   // rMXTBL
    endtask

    // Test: decode_alu_sub
    task automatic test_decode_alu_sub();
        // SUBLW instruction: opcode 0x0C with literal
        // Format: SUBLW k -> opcode: 0000 1100 kkkk kkkk (0x0Ckk)
        // This is SUB literal from WREG
        // Expected decode:
        // MXALU: SUB

        $display("Test: decode_alu_sub");
        do_reset();
        init_memory();

        // Load SUBLW 0x33 instruction at address 0
        load_instruction(20'h00000, 16'h0C33);

        run_to_decode_phase();

        check_decode("decode_alu_sub",
                     MXSRC_WREG,
                     MXTGT_LIT,
                     MXDST_WREG,
                     MXALU_SUB,
                     MXBSR_NUL,
                     MXSKP_NON,
                     MXNPC_INC,
                     MXSTA_CZN,
                     MXBCC_BNN,
                     MXSTK_NONE,
                     MXSHA_NONE,
                     MXTBL_NOP);
    endtask

    // Test: decode_alu_and
    task automatic test_decode_alu_and();
        // ANDLW instruction: opcode 0x0B with literal
        // Format: ANDLW k -> opcode: 0000 1011 kkkk kkkk (0x0Bkk)
        // Expected decode:
        // MXALU: AND

        $display("Test: decode_alu_and");
        do_reset();
        init_memory();

        // Load ANDLW 0x0F instruction at address 0
        load_instruction(20'h00000, 16'h0B0F);

        run_to_decode_phase();

        check_decode("decode_alu_and",
                     MXSRC_WREG,
                     MXTGT_LIT,
                     MXDST_WREG,
                     MXALU_AND,
                     MXBSR_NUL,
                     MXSKP_NON,
                     MXNPC_INC,
                     MXSTA_ZN,    // AND updates Z, N
                     MXBCC_BNN,
                     MXSTK_NONE,
                     MXSHA_NONE,
                     MXTBL_NOP);
    endtask

    // Test: decode_alu_xor
    task automatic test_decode_alu_xor();
        // XORLW instruction: opcode 0x0A with literal
        // Format: XORLW k -> opcode: 0000 1010 kkkk kkkk (0x0Akk)
        // Expected decode:
        // MXALU: XOR

        $display("Test: decode_alu_xor");
        do_reset();
        init_memory();

        // Load XORLW 0x55 instruction at address 0
        load_instruction(20'h00000, 16'h0A55);

        run_to_decode_phase();

        check_decode("decode_alu_xor",
                     MXSRC_WREG,
                     MXTGT_LIT,
                     MXDST_WREG,
                     MXALU_XOR,
                     MXBSR_NUL,
                     MXSKP_NON,
                     MXNPC_INC,
                     MXSTA_ZN,    // XOR updates Z, N
                     MXBCC_BNN,
                     MXSTK_NONE,
                     MXSHA_NONE,
                     MXTBL_NOP);
    endtask

    // Test: decode_branch
    task automatic test_decode_branch();
        // BZ instruction: branch if zero
        // Format: BZ k -> opcode: 1110 0000 kkkk kkkk (0xE0kk)
        // Expected decode:
        // MXSKP: NON (BZ uses skip logic? Actually BZ is a branch, not skip)
        // MXNPC: BCC (branch on condition)
        // MXBCC: BZ
        // MXSTA: NONE (branch doesn't modify status)

        $display("Test: decode_branch");
        do_reset();
        init_memory();

        // Load BZ 0x10 instruction at address 0
        load_instruction(20'h00000, 16'hE010);

        run_to_decode_phase();

        check_decode("decode_branch",
                     MXSRC_MASK,  // Branch uses mask for condition? Check spec
                     MXTGT_MASK,
                     MXDST_NULL,  // Branch doesn't write
                     MXALU_XOR,   // Branch might use ALU for comparison
                     MXBSR_NUL,
                     MXSKP_NON,   // Branch, not skip
                     MXNPC_BCC,   // Branch on condition code
                     MXSTA_NONE,  // No status update
                     MXBCC_BZ,    // Branch if zero
                     MXSTK_NONE,
                     MXSHA_NONE,
                     MXTBL_NOP);
    endtask

    // Test: decode_call
    task automatic test_decode_call();
        // CALL instruction: call subroutine
        // Format: CALL k -> opcode: 1110 1100 kkkk kkkk (0xECkk) for low byte
        // Actually CALL is a two-word instruction: 0xECkk followed by 0xF0kk
        // Expected decode:
        // MXNPC: FAR (far jump)
        // MXSTK: PUSH
        // MXSHA: CALL

        $display("Test: decode_call");
        do_reset();
        init_memory();

        // Load CALL instruction at address 0
        // First word: 0xEC00 (CALL low byte)
        // Second word: 0xF000 (CALL high byte)
        load_instruction(20'h00000, 16'hEC34);
        load_instruction(20'h00002, 16'hF012);

        run_to_decode_phase();

        check_decode("decode_call",
                     MXSRC_MASK,
                     MXTGT_MASK,
                     MXDST_NULL,
                     MXALU_XOR,   // May vary
                     MXBSR_NUL,
                     MXSKP_NON,
                     MXNPC_FAR,   // Far jump
                     MXSTA_NONE,
                     MXBCC_BNN,
                     MXSTK_PUSH,  // Push return address
                     MXSHA_CALL,  // Call shadow
                     MXTBL_NOP);
    endtask

    // Test: decode_movlw
    task automatic test_decode_movlw();
        // MOVLW instruction: move literal to WREG
        // Format: MOVLW k -> opcode: 0000 1110 kkkk kkkk (0x0Ekk)
        // Expected decode:
        // MXSRC: LIT (source is literal)
        // MXTGT: WREG (target is WREG)
        // MXDST: WREG
        // MXALU: IOR (move is often implemented as OR with 0)
        // MXSTA: NONE (MOV doesn't affect flags)

        $display("Test: decode_movlw");
        do_reset();
        init_memory();

        // Load MOVLW 0x42 instruction at address 0
        load_instruction(20'h00000, 16'h0E42);

        run_to_decode_phase();

        check_decode("decode_movlw",
                     MXSRC_LIT,   // Source is literal
                     MXTGT_WREG,  // Target is WREG
                     MXDST_WREG,  // Destination is WREG
                     MXALU_IOR,   // MOV is OR with 0
                     MXBSR_NUL,
                     MXSKP_NON,
                     MXNPC_INC,
                     MXSTA_NONE,  // MOVLW doesn't affect status
                     MXBCC_BNN,
                     MXSTK_NONE,
                     MXSHA_NONE,
                     MXTBL_NOP);
    endtask

    // Test: decode_table_op
    task automatic test_decode_table_op();
        // TBLRD* instruction: table read
        // Format: TBLRD* -> opcode: 0000 0000 0000 1000 (0x0008) for TBLRD
        // TBLRD*+ -> 0x0009, TBLRD*- -> 0x000A, TBLRD+* -> 0x000B
        // Expected decode:
        // MXTBL: RD, RDINC, RDDEC, RDPRE depending on variant
        // MXDST: WREG (table read puts data in TABLAT, then to WREG)
        // MXALU: IOR (pass through)

        $display("Test: decode_table_op");
        do_reset();
        init_memory();

        // Load TBLRD* instruction at address 0
        load_instruction(20'h00000, 16'h0008);

        run_to_decode_phase();

        check_decode("decode_table_op",
                     MXSRC_MASK,
                     MXTGT_MASK,
                     MXDST_WREG,  // Destination is WREG (via TABLAT)
                     MXALU_IOR,   // Pass through
                     MXBSR_NUL,
                     MXSKP_NON,
                     MXNPC_INC,
                     MXSTA_NONE,
                     MXBCC_BNN,
                     MXSTK_NONE,
                     MXSHA_NONE,
                     MXTBL_RD);   // Table read
    endtask

    // Additional corner case tests
    task automatic test_decode_alu_add_file();
        // ADDWF instruction: add WREG to file register
        // Format: ADDWF f,d -> opcode: 0010 01df ffff ffff
        // d=0: destination WREG, d=1: destination file
        // Expected decode for ADDWF f,1:
        // MXSRC: FILE
        // MXTGT: WREG
        // MXDST: FILE
        // MXALU: ADD

        $display("Test: decode_alu_add_file");
        do_reset();
        init_memory();

        // Load ADDWF 0x20,1 instruction at address 0
        // opcode: 0010 0111 0010 0000 = 0x2720
        load_instruction(20'h00000, 16'h2720);

        run_to_decode_phase();

        check_decode("decode_alu_add_file",
                     MXSRC_FILE,
                     MXTGT_WREG,
                     MXDST_FILE,
                     MXALU_ADD,
                     MXBSR_BSR,   // Uses BSR for file addressing
                     MXSKP_NON,
                     MXNPC_INC,
                     MXSTA_CZN,
                     MXBCC_BNN,
                     MXSTK_NONE,
                     MXSHA_NONE,
                     MXTBL_NOP);
    endtask

    // Test decode with skip condition
    task automatic test_decode_skip();
        // INCFSZ instruction: increment file, skip if zero
        // Format: INCFSZ f,d -> opcode: 0011 11df ffff ffff
        // Expected decode:
        // MXSKP: SZ (skip if zero)
        // MXALU: ADD (increment is add 1)

        $display("Test: decode_skip");
        do_reset();
        init_memory();

        // Load INCFSZ 0x20,1 instruction at address 0
        // opcode: 0011 1111 0010 0000 = 0x3F20
        load_instruction(20'h00000, 16'h3F20);

        run_to_decode_phase();

        check_decode("decode_skip",
                     MXSRC_FILE,
                     MXTGT_LIT,   // Literal 1
                     MXDST_FILE,
                     MXALU_ADD,
                     MXBSR_BSR,
                     MXSKP_SZ,    // Skip if zero
                     MXNPC_INC,   // Normally increment PC
                     MXSTA_NONE,  // Increment doesn't affect status? Check spec
                     MXBCC_BNN,
                     MXSTK_NONE,
                     MXSHA_NONE,
                     MXTBL_NOP);
    endtask

    // Test decode return
    task automatic test_decode_return();
        // RETURN instruction
        // Format: RETURN -> opcode: 0000 0000 0001 0010 (0x0012)
        // Expected decode:
        // MXNPC: RET
        // MXSTK: POP
        // MXSHA: RET

        $display("Test: decode_return");
        do_reset();
        init_memory();

        // Load RETURN instruction at address 0
        load_instruction(20'h00000, 16'h0012);

        run_to_decode_phase();

        check_decode("decode_return",
                     MXSRC_MASK,
                     MXTGT_MASK,
                     MXDST_NULL,
                     MXALU_XOR,
                     MXBSR_NUL,
                     MXSKP_NON,
                     MXNPC_RET,   // Return
                     MXSTA_NONE,
                     MXBCC_BNN,
                     MXSTK_POP,   // Pop stack
                     MXSHA_RET,   // Return shadow
                     MXTBL_NOP);
    endtask

    // Main test sequence
    initial begin
        $display("Starting REQ_INSTRUCTION_DECODE tests...");

        // Run all tests
        test_decode_alu_add();
        test_decode_alu_sub();
        test_decode_alu_and();
        test_decode_alu_xor();
        test_decode_branch();
        test_decode_call();
        test_decode_movlw();
        test_decode_table_op();
        test_decode_alu_add_file();
        test_decode_skip();
        test_decode_return();

        $display("PASS: [REQ_INSTRUCTION_DECODE]");
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
