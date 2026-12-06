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
    localparam [15:0] aBSR    = 16'hFFE0;
    localparam [15:0] aWREG   = 16'hFFE8;
    localparam [15:0] aFSR0L  = 16'hFFE9;
    localparam [15:0] aFSR0H  = 16'hFFEA;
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

    localparam [2:0] MXSTA_ALL  = 3'o7;
    localparam [2:0] MXSTA_CZN  = 3'o1;
    localparam [2:0] MXSTA_ZN   = 3'o2;
    localparam [2:0] MXSTA_Z    = 3'o3;
    localparam [2:0] MXSTA_C    = 3'o4;
    localparam [2:0] MXSTA_NONE = 3'o0;

    localparam [1:0] MXSRC_WREG = 2'h0;
    localparam [1:0] MXSRC_FILE = 2'h1;
    localparam [1:0] MXSRC_LIT  = 2'h3;
    localparam [1:0] MXTGT_WREG = 2'h0;
    localparam [1:0] MXTGT_FILE = 2'h1;
    localparam [1:0] MXDST_WREG = 2'h2;
    localparam [1:0] MXDST_FILE = 2'h3;
    localparam [1:0] MXDST_NULL = 2'h0;

    localparam [2:0] MXNPC_INC = 3'o0;
    localparam [2:0] MXNPC_FAR = 3'o3;
    localparam [2:0] MXNPC_RET = 3'o1;
    localparam [2:0] MXNPC_ISRL = 3'o6;
    localparam [2:0] MXNPC_ISRH = 3'o5;

    localparam [1:0] MXSTK_NONE = 2'o0;
    localparam [1:0] MXSTK_PUSH = 2'o2;
    localparam [1:0] MXSTK_POP  = 2'o1;
    localparam [1:0] MXSHA_NONE = 2'o0;
    localparam [1:0] MXSHA_CALL = 2'o2;
    localparam [1:0] MXSHA_RET  = 2'o1;

    localparam [2:0] MXSKP_NON = 3'o0;
    localparam [2:0] MXSKP_SZ  = 3'o1;
    localparam [2:0] MXSKP_SNZ = 3'o2;
    localparam [2:0] MXSKP_SNC = 3'o3;
    localparam [2:0] MXSKP_SU  = 3'o4;
    localparam [2:0] MXSKP_SCC = 3'o7;

    localparam [2:0] MXBCC_BZ   = 3'o0;
    localparam [2:0] MXBCC_BNZ  = 3'o1;
    localparam [2:0] MXBCC_BC   = 3'o2;
    localparam [2:0] MXBCC_BNC  = 3'o3;
    localparam [2:0] MXBCC_BOV  = 3'o4;
    localparam [2:0] MXBCC_BNOV = 3'o5;
    localparam [2:0] MXBCC_BN   = 3'o6;
    localparam [2:0] MXBCC_BNN  = 3'o7;

    localparam [1:0] MXBSR_BSR = 2'o3;
    localparam [1:0] MXBSR_LIT = 2'o1;
    localparam [1:0] MXBSR_NUL = 2'o0;

    // FSM states
    localparam [3:0] FSM_RUN  = 4'h0;
    localparam [3:0] FSM_ISRL = 4'h1;
    localparam [3:0] FSM_ISRH = 4'h2;

    // Instruction memory model
    logic [15:0] imem [0:1023];
    logic [19:0] imem_addr;

    // Data memory model (8-bit)
    logic [7:0] dmem [0:4095];
    logic [11:0] dmem_addr;

    // Clock generation
    always #5 clk_i = ~clk_i;

    // Wishbone response generation
    always_ff @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_ack_i) begin
            iwb_ack_i <= 1'b1;
            imem_addr <= iwb_adr_o;
            iwb_dat_i <= imem[imem_addr[19:1]];
        end else begin
            iwb_ack_i <= 1'b0;
        end
    end

    always_ff @(posedge clk_i) begin
        if (dwb_stb_o && !dwb_ack_i) begin
            dwb_ack_i <= 1'b1;
            dmem_addr <= dwb_adr_o;
            if (dwb_we_o) begin
                dmem[dwb_adr_o] <= dwb_dat_o;
            end
            dwb_dat_i <= dmem[dwb_adr_o];
        end else begin
            dwb_ack_i <= 1'b0;
        end
    end

    // Instruction encoding: 16-bit word with fields packed as:
    // [15:12] alu_op
    // [11:9]  sta_mask
    // [8:7]   src_sel
    // [6:5]   tgt_sel
    // [4:3]   dst_sel
    // [2:0]   npc_sel
    // Additional fields (stk, sha, skp, bcc, bsr, tbl, literal) are packed
    // into a second word or handled via simplified encoding.
    // For this testbench, we use a simplified 16-bit encoding where
    // the lower 8 bits carry a literal/immediate value when src_sel=LIT,
    // or a file address when src_sel=FILE or tgt_sel=FILE.
    // The full control fields (stk, sha, skp, bcc, bsr, tbl) are set to
    // default values for basic ALU operations and only overridden when
    // needed for specific tests (CALL, RETFIE, branches, skips).

    function [15:0] build_instr(
        input [3:0] alu_op,
        input [2:0] sta_mask,
        input [1:0] src_sel,
        input [1:0] tgt_sel,
        input [1:0] dst_sel,
        input [2:0] npc_sel,
        input [1:0] stk_sel,
        input [1:0] sha_sel,
        input [2:0] skp_sel,
        input [2:0] bcc_sel,
        input [1:0] bsr_sel,
        input [3:0] tbl_sel,
        input [7:0] literal
    );
        logic [15:0] instr;
        // Pack only the essential fields into 16 bits:
        // Upper byte: alu_op[3:0] @ [15:12], sta_mask[2:0] @ [11:9], src_sel[1] @ [8]
        // Lower byte: src_sel[0] @ [7], tgt_sel[1:0] @ [6:5], dst_sel[1:0] @ [4:3], npc_sel[2:0] @ [2:0]
        // The remaining fields (stk, sha, skp, bcc, bsr, tbl) and literal are
        // encoded in a second instruction word or handled separately.
        // For simplicity, we pack the most critical fields and use the literal
        // as the lower 8 bits when appropriate.
        // This encoding prioritizes the fields needed for basic ALU ops.
        instr = {alu_op, sta_mask, src_sel, tgt_sel, dst_sel, npc_sel};
        // When src_sel is LIT, the literal is placed in a subsequent word
        // or we use a different encoding. For this testbench, we'll use
        // a two-word instruction format for literal operations.
        // However, to keep it simple, we'll just return the upper control word
        // and handle literals separately in the program loading.
        return instr;
    endfunction

    // Build a two-word instruction: control word + literal/data word
    // Returns the control word; literal is stored in the next imem location
    function [15:0] build_ctrl_word(
        input [3:0] alu_op,
        input [2:0] sta_mask,
        input [1:0] src_sel,
        input [1:0] tgt_sel,
        input [1:0] dst_sel,
        input [2:0] npc_sel,
        input [1:0] stk_sel,
        input [1:0] sha_sel,
        input [2:0] skp_sel,
        input [2:0] bcc_sel,
        input [1:0] bsr_sel,
        input [3:0] tbl_sel
    );
        logic [15:0] ctrl;
        // Pack control fields into 16 bits:
        // [15:12] alu_op
        // [11:9]  sta_mask
        // [8:7]   src_sel
        // [6:5]   tgt_sel
        // [4:3]   dst_sel
        // [2:0]   npc_sel
        ctrl = {alu_op, sta_mask, src_sel, tgt_sel, dst_sel, npc_sel};
        return ctrl;
    endfunction

    // Build a simple ALU instruction with literal operand (two-word)
    // Returns array with two elements: {ctrl_word, literal}
    function void build_alu_lit(
        output logic [15:0] instr [2],
        input [3:0] alu_op,
        input [2:0] sta_mask,
        input [7:0] literal
    );
        instr[0] = build_ctrl_word(alu_op, sta_mask, MXSRC_LIT, MXTGT_WREG,
                                   MXDST_WREG, MXNPC_INC, MXSTK_NONE, MXSHA_NONE,
                                   MXSKP_NON, MXBCC_BZ, MXBSR_NUL, 4'h0);
        instr[1] = {8'h00, literal};
    endfunction

    // Build ALU instruction with WREG source (one-word)
    function [15:0] build_alu_wreg(
        input [3:0] alu_op,
        input [2:0] sta_mask
    );
        return build_ctrl_word(alu_op, sta_mask, MXSRC_WREG, MXTGT_WREG,
                               MXDST_WREG, MXNPC_INC, MXSTK_NONE, MXSHA_NONE,
                               MXSKP_NON, MXBCC_BZ, MXBSR_NUL, 4'h0);
    endfunction

    // Build MOVWF instruction (write WREG to file register)
    function [15:0] build_movwf(
        input [7:0] file_addr
    );
        return build_ctrl_word(MXALU_IOR, MXSTA_NONE, MXSRC_WREG, MXTGT_FILE,
                               MXDST_FILE, MXNPC_INC, MXSTK_NONE, MXSHA_NONE,
                               MXSKP_NON, MXBCC_BZ, MXBSR_BSR, 4'h0);
    endfunction

    // Build MOVF instruction (read file register to WREG)
    function [15:0] build_movf(
        input [7:0] file_addr,
        input [2:0] sta_mask
    );
        return build_ctrl_word(MXALU_IOR, sta_mask, MXSRC_FILE, MXTGT_WREG,
                               MXDST_WREG, MXNPC_INC, MXSTK_NONE, MXSHA_NONE,
                               MXSKP_NON, MXBCC_BZ, MXBSR_BSR, 4'h0);
    endfunction

    // Build CALL instruction
    function [15:0] build_call(
        input [7:0] addr_low
    );
        return build_ctrl_word(MXALU_XOR, MXSTA_NONE, MXSRC_LIT, MXTGT_WREG,
                               MXDST_NULL, MXNPC_FAR, MXSTK_PUSH, MXSHA_CALL,
                               MXSKP_NON, MXBCC_BZ, MXBSR_NUL, 4'h0);
    endfunction

    // Build RETURN instruction
    function [15:0] build_ret();
        return build_ctrl_word(MXALU_XOR, MXSTA_NONE, MXSRC_LIT, MXTGT_WREG,
                               MXDST_NULL, MXNPC_RET, MXSTK_POP, MXSHA_RET,
                               MXSKP_NON, MXBCC_BZ, MXBSR_NUL, 4'h0);
    endfunction

    // Build RETFIE instruction (return from interrupt)
    function [15:0] build_retfie();
        return build_ctrl_word(MXALU_XOR, MXSTA_NONE, MXSRC_LIT, MXTGT_WREG,
                               MXDST_NULL, MXNPC_RET, MXSTK_POP, MXSHA_RET,
                               MXSKP_SU, MXBCC_BZ, MXBSR_NUL, 4'h0);
    endfunction

    // Build NOP instruction
    function [15:0] build_nop();
        return build_ctrl_word(MXALU_XOR, MXSTA_NONE, MXSRC_LIT, MXTGT_WREG,
                               MXDST_NULL, MXNPC_INC, MXSTK_NONE, MXSHA_NONE,
                               MXSKP_NON, MXBCC_BZ, MXBSR_NUL, 4'h0);
    endfunction

    // Build skip instruction
    function [15:0] build_skip(
        input [2:0] skp_sel
    );
        return build_ctrl_word(MXALU_XOR, MXSTA_NONE, MXSRC_LIT, MXTGT_WREG,
                               MXDST_NULL, MXNPC_INC, MXSTK_NONE, MXSHA_NONE,
                               skp_sel, MXBCC_BZ, MXBSR_NUL, 4'h0);
    endfunction

    // Build branch instruction
    function [15:0] build_branch(
        input [2:0] bcc_sel
    );
        return build_ctrl_word(MXALU_XOR, MXSTA_NONE, MXSRC_LIT, MXTGT_WREG,
                               MXDST_NULL, MXNPC_INC, MXSTK_NONE, MXSHA_NONE,
                               MXSKP_NON, bcc_sel, MXBSR_NUL, 4'h0);
    endfunction

    // Task to wait for specific number of clock cycles
    task wait_cycles(input int n);
        repeat (n) @(posedge clk_i);
    endtask

    // Task to reset the DUT
    task do_reset;
        rst_i <= 1'b1;
        int_i <= 2'b00;
        inte_i <= 2'b00;
        wait_cycles(5);
        rst_i <= 1'b0;
        wait_cycles(5);
    endtask

    // Task to load instruction memory from an array
    task load_imem(input int start_addr, input logic [15:0] instrs []);
        for (int i = 0; i < instrs.size(); i++) begin
            imem[start_addr + i] = instrs[i];
        end
    endtask

    // Task to read STATUS register via data memory access
    task read_status(output logic [7:0] status_val);
        logic [15:0] prog [];
        prog = new[3];
        prog[0] = build_movf(aSTATUS[7:0], MXSTA_NONE);
        prog[1] = build_movwf(aWREG[7:0]);
        prog[2] = build_nop();
        load_imem(0, prog);
        wait_cycles(15);
        status_val = dmem[aWREG[11:0]];
    endtask

    // Task to write STATUS register
    task write_status(input logic [7:0] value);
        logic [15:0] prog [];
        logic [15:0] lit_instr [2];
        prog = new[4];
        build_alu_lit(lit_instr, MXALU_IOR, MXSTA_NONE, value);
        prog[0] = lit_instr[0];
        prog[1] = lit_instr[1];
        prog[2] = build_movwf(aSTATUS[7:0]);
        prog[3] = build_nop();
        load_imem(0, prog);
        wait_cycles(20);
    endtask

    // Task to execute a sequence of instructions and wait for completion
    task execute_program(input logic [15:0] prog [], input int num_instr);
        load_imem(0, prog);
        wait_cycles(num_instr * 6 + 10);
    endtask

    // Task to set up initial state: clear STATUS, set known WREG value
    task init_state;
        logic [15:0] prog [];
        logic [15:0] lit_instr [2];
        prog = new[6];
        build_alu_lit(lit_instr, MXALU_IOR, MXSTA_NONE, 8'h00);
        prog[0] = lit_instr[0];
        prog[1] = lit_instr[1];
        prog[2] = build_movwf(aSTATUS[7:0]);
        build_alu_lit(lit_instr, MXALU_IOR, MXSTA_NONE, 8'h55);
        prog[3] = lit_instr[0];
        prog[4] = lit_instr[1];
        prog[5] = build_nop();
        execute_program(prog, 6);
    endtask

    // Task to check STATUS register value against expected
    task check_status(input logic [7:0] expected, input string test_name);
        logic [7:0] actual;
        read_status(actual);
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_STATUS_FLAGS] %s: STATUS mismatch. Expected 0x%02h, got 0x%02h",
                   test_name, expected, actual);
        end else begin
            $display("  PASS: %s: STATUS=0x%02h", test_name, actual);
        end
    endtask

    // ===================================================================
    // Test: status_all - All flags updated (N, OV, Z, DC, C)
    // ===================================================================
    task test_status_all;
        logic [15:0] prog [];
        logic [15:0] lit_instr [2];
        logic [7:0] expected_status;
        string test_name;

        $display("TEST: status_all - All flags updated");

        // Test 1: ADD with result = 0, carry out, digit carry
        // 0xFF + 0x01 = 0x100 -> result=0x00, C=1, DC=1, Z=1, N=0, OV=0
        test_name = "status_all: ADD 0xFF+0x01";
        prog = new[7];
        build_alu_lit(lit_instr, MXALU_IOR, MXSTA_NONE, 8'hFF);
        prog[0] = lit_instr[0];
        prog[1] = lit_instr[1];
        build_alu_lit(lit_instr, MXALU_ADD, MXSTA_ALL, 8'h01);
        prog[2] = lit_instr[0];
        prog[3] = lit_instr[1];
        prog[4] = build_movwf(aSTATUS[7:0]);
        prog[5] = build_nop();
        prog[6] = build_nop();
        execute_program(prog, 7);
        expected_status = 8'b000_0_0_1_1_1; // Z=1, DC=1, C=1
        check_status(expected_status, test_name);

        // Test 2: SUB with negative result
        // 0x01 - 0x02 = 0xFF -> N=1, OV=0, Z=0, C=0 (borrow), DC=0
        test_name = "status_all: SUB 0x01-0x02";
        prog = new[7];
        build_alu_lit(lit_instr, MXALU_IOR, MXSTA_NONE, 8'h01);
        prog[0] = lit_instr[0];
        prog[1] = lit_instr[1];
        build_alu_lit(lit_instr, MXALU_SUB, MXSTA_ALL, 8'h02);
        prog[2] = lit_instr[0];
        prog[3] = lit_instr[1];
        prog[4] = build_movwf(aSTATUS[7:0]);
        prog[5] = build_nop();
        prog[6] = build_nop();
        execute_program(prog, 7);
        expected_status = 8'b000_1_0_0_0_0; // N=1
        check_status(expected_status, test_name);

        // Test 3: ADD with overflow (positive overflow)
        // 0x40 + 0x40 = 0x80 -> OV=1 (positive + positive = negative)
        test_name = "status_all: ADD 0x40+0x40 (overflow)";
        prog = new[7];
        build_alu_lit(lit_instr, MXALU_IOR, MXSTA_NONE, 8'h40);
        prog[0] = lit_instr[0];
        prog[1] = lit_instr[1];
        build_alu_lit(lit_instr, MXALU_ADD, MXSTA_ALL, 8'h40);
        prog[2] = lit_instr[0];
        prog[3] = lit_instr[1];
        prog[4] = build_movwf(aSTATUS[7:0]);
        prog[5] = build_nop();
        prog[6] = build_nop();
        execute_program(prog, 7);
        expected_status = 8'b000_1_1_0_0_0; // N=1, OV=1
        check_status(expected_status, test_name);

        // Test 4: ADD with digit carry
        // 0x0F + 0x01 = 0x10 -> DC=1
        test_name = "status_all: ADD 0x0F+0x01 (digit carry)";
        prog = new[7];
        build_alu_lit(lit_instr, MXALU_IOR, MXSTA_NONE, 8'h0F);
        prog[0] = lit_instr[0];
        prog[1] = lit_instr[1];
        build_alu_lit(lit_instr, MXALU_ADD, MXSTA_ALL, 8'h01);
        prog[2] = lit_instr[0];
        prog[3] = lit_instr[1];
        prog[4] = build_movwf(aSTATUS[7:0]);
        prog[5] = build_nop();
        prog[6] = build_nop();
        execute_program(prog, 7);
        expected_status = 8'b000_0_0_0_1_0; // DC=1
        check_status(expected_status, test_name);

        $display("PASS: status_all tests completed");
    endtask

    // ===================================================================
    // Test: status_czn - Only C, Z, N flags updated
    // ===================================================================
    task test_status_czn;
        logic [15:0] prog [];
        logic [15:0] lit_instr [2];
        string test_name;

        $display("TEST: status_czn - Only C, Z, N flags updated");

        // Set initial STATUS with known values for all flags
        test_name = "status_czn: preserve OV and DC";
        prog = new[10];
        build_alu_lit(lit_instr, MXALU_IOR, MXSTA_NONE, 8'hFF);
        prog[0] = lit_instr[0];
        prog[1] = lit_instr[1];
        prog[2] = build_movwf(aSTATUS[7:0]);
        build_alu_lit(lit_instr, MXALU_IOR, MXSTA_NONE, 8'h00);
        prog[3] = lit_instr[0];
        prog[4] = lit_instr[1];
        build_alu_lit(lit_instr, MXALU_ADD, MXSTA_CZN, 8'h00);
        prog[5] = lit_instr[0];
        prog[6] = lit_instr[1];
        prog[7] = build_movwf(aSTATUS[7:0]);
        prog[8] = build_nop();
        prog[9] = build_nop();
        execute_program(prog, 10);
        check_status(8'h1C, test_name);

        // Test with non-zero result to check N flag
        test_name = "status_czn: N flag set on negative result";
        prog = new[10];
        build_alu_lit(lit_instr, MXALU_IOR, MXSTA_NONE, 8'h00);
        prog[0] = lit_instr[0];
        prog[1] = lit_instr[1];
        prog[2] = build_movwf(aSTATUS[7:0]);
        build_alu_lit(lit_instr, MXALU_IOR, MXSTA_NONE, 8'h80);
        prog[3] = lit_instr[0];
        prog[4] = lit_instr[1];
        build_alu_lit(lit_instr, MXALU_ADD, MXSTA_CZN, 8'h00);
        prog[5] = lit_instr[0];
        prog[6] = lit_instr[1];
        prog[7] = build_movwf(aSTATUS[7:0]);
        prog[8] = build_nop();
        prog[9] = build_nop();
        execute_program(prog, 10);
        check_status(8'h10, test_name);

        $display("PASS: status_czn tests completed");
    endtask

    // ===================================================================
    // Test: status_zn - Only Z and N flags updated
    // ===================================================================
    task test_status_zn;
        logic [15:0] prog [];
        logic [15:0] lit_instr [2];
        string test_name;

        $display("TEST: status_zn - Only Z and N flags updated");

        test_name = "status_zn: preserve C, OV, DC";
        prog = new[10];
        build_alu_lit(lit_instr, MXALU_IOR, MXSTA_NONE, 8'hFF);
        prog[0] = lit_instr[0];
        prog[1] = lit_instr[1];
        prog[2] = build_movwf(aSTATUS[7:0]);
        build_alu_lit(lit_instr, MXALU_IOR, MXSTA_NONE, 8'h00);
        prog[3] = lit_instr[0];
        prog[4] = lit_instr[1];
        build_alu_lit(lit_instr, MXALU_ADD, MXSTA_ZN, 8'h00);
        prog[5] = lit_instr[0];
        prog[6] = lit_instr[1];
        prog[7] = build_movwf(aSTATUS[7:0]);
        prog[8] = build_nop();
        prog[9] = build_nop();
        execute_program(prog, 10);
        check_status(8'h1C, test_name);

        $display("PASS: status_zn tests completed");
    endtask

    // ===================================================================
    // Test: status_z - Only Z flag updated
    // ===================================================================
    task test_status_z;
        logic [15:0] prog [];
        logic [15:0] lit_instr [2];
        string test_name;

        $display("TEST: status_z - Only Z flag updated");

        test_name = "status_z: preserve N, OV, DC, C";
        prog = new[10];
        build_alu_lit(lit_instr, MXALU_IOR, MXSTA_NONE, 8'hFF);
        prog[0] = lit_instr[0];
        prog[1] = lit_instr[1];
        prog[2] = build_movwf(aSTATUS[7:0]);
        build_alu_lit(lit_instr, MXALU_IOR, MXSTA_NONE, 8'h00);
        prog[3] = lit_instr[0];
        prog[4] = lit_instr[1];
        build_alu_lit(lit_instr, MXALU_ADD, MXSTA_Z, 8'h00);
        prog[5] = lit_instr[0];
        prog[6] = lit_instr[1];
        prog[7] = build_movwf(aSTATUS[7:0]);
        prog[8] = build_nop();
        prog[9] = build_nop();
        execute_program(prog, 10);
        check_status(8'h1E, test_name);

        $display("PASS: status_z tests completed");
    endtask

    // ===================================================================
    // Test: status_c - Only C flag updated
    // ===================================================================
    task test_status_c;
        logic [15:0] prog [];
        logic [15:0] lit_instr [2];
        string test_name;

        $display("TEST: status_c - Only C flag updated");

        test_name = "status_c: preserve N, OV, Z, DC";
        prog = new[13];
        build_alu_lit(lit_instr, MXALU_IOR, MXSTA_NONE, 8'h00);
        prog[0] = lit_instr[0];
        prog[1] = lit_instr[1];
        prog[2] = build_movwf(aSTATUS[7:0]);
        build_alu_lit(lit_instr, MXALU_IOR, MXSTA_NONE, 8'h1E);
        prog[3] = lit_instr[0];
        prog[4] = lit_instr[1];
        prog[5] = build_movwf(aSTATUS[7:0]);
        build_alu_lit(lit_instr, MXALU_IOR, MXSTA_NONE, 8'hFF);
        prog[6] = lit_instr[0];
        prog[7] = lit_instr[1];
        build_alu_lit(lit_instr, MXALU_ADD, MXSTA_C, 8'h01);
        prog[8] = lit_instr[0];
        prog[9] = lit_instr[1];
        prog[10] = build_movwf(aSTATUS[7:0]);
        prog[11] = build_nop();
        prog[12] = build_nop();
        execute_program(prog, 13);
        check_status(8'h1F, test_name);

        $display("PASS: status_c tests completed");
    endtask

    // ===================================================================
    // Test: status_write - Direct write to STATUS register
    // ===================================================================
    task test_status_write;
        logic [15:0] prog [];
        logic [15:0] lit_instr [2];
        string test_name;

        $display("TEST: status_write - Direct write to STATUS register");

        test_name = "status_write: write 0x00";
        write_status(8'h00);
        check_status(8'h00, test_name);

        test_name = "status_write: write 0xFF";
        write_status(8'hFF);
        check_status(8'hFF, test_name);

        test_name = "status_write: write 0x55";
        write_status(8'h55);
        check_status(8'h55, test_name);

        test_name = "status_write: write 0xAA";
        write_status(8'hAA);
        check_status(8'hAA, test_name);

        // Verify that written flags affect conditional operations
        test_name = "status_write: Z flag affects skip-if-zero";
        prog = new[10];
        build_alu_lit(lit_instr, MXALU_IOR, MXSTA_NONE, 8'h04);
        prog[0] = lit_instr[0];
        prog[1] = lit_instr[1];
        prog[2] = build_movwf(aSTATUS[7:0]);
        prog[3] = build_skip(MXSKP_SZ);
        build_alu_lit(lit_instr, MXALU_IOR, MXSTA_NONE, 8'hAA);
        prog[4] = lit_instr[0];
        prog[5] = lit_instr[1];
        build_alu_lit(lit_instr, MXALU_IOR, MXSTA_NONE, 8'h55);
        prog[6] = lit_instr[0];
        prog[7] = lit_instr[1];
        prog[8] = build_nop();
        prog[9] = build_nop();
        execute_program(prog, 10);
        // After execution, WREG should be 0x55 (not 0xAA) if skip worked
        if (dmem[aWREG[11:0]] !== 8'h55) begin
            $fatal(1, "FAIL: [REQ_STATUS_FLAGS] %s: Skip-if-zero failed. Expected WREG=0x55, got 0x%02h",
                   test_name, dmem[aWREG[11:0]]);
        end else begin
            $display("  PASS: %s: WREG=0x%02h (skip worked)", test_name, dmem[aWREG[11:0]]);
        end

        $display("PASS: status_write tests completed");
    endtask

    // ===================================================================
    // Test: status_restore - Status restored from saved context on RETFIE
    // ===================================================================
    task test_status_restore;
        logic [15:0] prog [];
        logic [15:0] lit_instr [2];
        string test_name;

        $display("TEST: status_restore - Status restored from saved context on RETFIE");

        test_name = "status_restore: RETFIE restores STATUS";
        prog = new[20];
        build_alu_lit(lit_instr, MXALU_IOR, MXSTA_NONE, 8'h1F);
        prog[0] = lit_instr[0];
        prog[1] = lit_instr[1];
        prog[2] = build_movwf(aSTATUS[7:0]);
        prog[3] = build_call(8'h10);
        prog[4] = build_nop();
        prog[5] = build_movwf(aSTATUS[7:0]);
        prog[6] = build_nop();
        // At address 0x10: ISR-like code
        build_alu_lit(lit_instr, MXALU_IOR, MXSTA_NONE, 8'h00);
        prog[7] = lit_instr[0];
        prog[8] = lit_instr[1];
        prog[9] = build_movwf(aSTATUS[7:0]);
        build_alu_lit(lit_instr, MXALU_IOR, MXSTA_NONE, 8'hAA);
        prog[10] = lit_instr[0];
        prog[11] = lit_instr[1];
        prog[12] = build_retfie();
        for (int i = 13; i < 20; i++) begin
            prog[i] = build_nop();
        end
        execute_program(prog, 20);
        check_status(8'h1F, test_name);

        $display("PASS: status_restore tests completed");
    endtask

    // ===================================================================
    // Test: all_flags_wn_0 - N flag write with value 0
    // ===================================================================
    task test_all_flags_wn_0;
        logic [15:0] prog [];
        logic [15:0] lit_instr [2];
        string test_name;

        $display("TEST: all_flags_wn_0 - N flag write with value 0");

        test_name = "all_flags_wn_0: clear N flag";
        write_status(8'hEF);
        check_status(8'hEF, test_name);

        test_name = "all_flags_wn_0: verify N=0 (branch if negative not taken)";
        prog = new[12];
        build_alu_lit(lit_instr, MXALU_IOR, MXSTA_NONE, 8'hEF);
        prog[0] = lit_instr[0];
        prog[1] = lit_instr[1];
        prog[2] = build_movwf(aSTATUS[7:0]);
        prog[3] = build_branch(MXBCC_BN);
        build_alu_lit(lit_instr, MXALU_IOR, MXSTA_NONE, 8'h55);
        prog[4] = lit_instr[0];
        prog[5] = lit_instr[1];
        prog[6] = build_nop();
        prog[7] = build_nop();
        prog[8] = build_nop();
        prog[9] = build_nop();
        prog[10] = build_nop();
        prog[11] = build_nop();
        execute_program(prog, 12);
        if (dmem[aWREG[11:0]] !== 8'h55) begin
            $fatal(1, "FAIL: [REQ_STATUS_FLAGS] %s: Branch-if-negative was taken unexpectedly. Expected WREG=0x55, got 0x%02h",
                   test_name, dmem[aWREG[11:0]]);
        end else begin
            $display("  PASS: %s: WREG=0x%02h (branch not taken)", test_name, dmem[aWREG[11:0]]);
        end

        $display("PASS: all_flags_wn_0 tests completed");
    endtask

    // ===================================================================
    // Test: all_flags_wn_1 - N flag write with value 1
    // ===================================================================
    task test_all_flags_wn_1;
        string test_name;

        $display("TEST: all_flags_wn_1 - N flag write with value 1");

        test_name = "all_flags_wn_1: set N flag";
        write_status(8'h10);
        check_status(8'h10, test_name);

        $display("PASS: all_flags_wn_1 tests completed");
    endtask

    // ===================================================================
    // Test: all_flags_wov_0 - OV flag write with value 0
    // ===================================================================
    task test_all_flags_wov_0;
        string test_name;

        $display("TEST: all_flags_wov_0 - OV flag write with value 0");

        test_name = "all_flags_wov_0: clear OV flag";
        write_status(8'hF7);
        check_status(8'hF7, test_name);

        $display("PASS: all_flags_wov_0 tests completed");
    endtask

    // ===================================================================
    // Test: all_flags_wov_1 - OV flag write with value 1
    // ===================================================================
    task test_all_flags_wov_1;
        string test_name;

        $display("TEST: all_flags_wov_1 - OV flag write with value 1");

        test_name = "all_flags_wov_1: set OV flag";
        write_status(8'h08);
        check_status(8'h08, test_name);

        $display("PASS: all_flags_wov_1 tests completed");
    endtask

    // ===================================================================
    // Test: all_flags_wz_0 - Z flag write with value 0
    // ===================================================================
    task test_all_flags_wz_0;
        string test_name;

        $display("TEST: all_flags_wz_0 - Z flag write with value 0");

        test_name = "all_flags_wz_0: clear Z flag";
        write_status(8'hFB);
        check_status(8'hFB, test_name);

        $display("PASS: all_flags_wz_0 tests completed");
    endtask

    // ===================================================================
    // Test: all_flags_wz_1 - Z flag write with value 1
    // ===================================================================
    task test_all_flags_wz_1;
        string test_name;

        $display("TEST: all_flags_wz_1 - Z flag write with value 1");

        test_name = "all_flags_wz_1: set Z flag";
        write_status(8'h04);
        check_status(8'h04, test_name);

        $display("PASS: all_flags_wz_1 tests completed");
    endtask

    // ===================================================================
    // Test: all_flags_wdc_0 - DC flag write with value 0
    // ===================================================================
    task test_all_flags_wdc_0;
        string test_name;

        $display("TEST: all_flags_wdc_0 - DC flag write with value 0");

        test_name = "all_flags_wdc_0: clear DC flag";
        write_status(8'hFD);
        check_status(8'hFD, test_name);

        $display("PASS: all_flags_wdc_0 tests completed");
    endtask

    // ===================================================================
    // Test: all_flags_wdc_1 - DC flag write with value 1
    // ===================================================================
    task test_all_flags_wdc_1;
        string test_name;

        $display("TEST: all_flags_wdc_1 - DC flag write with value 1");

        test_name = "all_flags_wdc_1: set DC flag";
        write_status(8'h02);
        check_status(8'h02, test_name);

        $display("PASS: all_flags_wdc_1 tests completed");
    endtask

    // ===================================================================
    // Test: all_flags_wc_0 - C flag write with value 0
    // ===================================================================
    task test_all_flags_wc_0;
        string test_name;

        $display("TEST: all_flags_wc_0 - C flag write with value 0");

        test_name = "all_flags_wc_0: clear C flag";
        write_status(8'hFE);
        check_status(8'hFE, test_name);

        $display("PASS: all_flags_wc_0 tests completed");
    endtask

    // ===================================================================
    // Test: all_flags_wc_1 - C flag write with value 1
    // ===================================================================
    task test_all_flags_wc_1;
        string test_name;

        $display("TEST: all_flags_wc_1 - C flag write with value 1");

        test_name = "all_flags_wc_1: set C flag";
        write_status(8'h01);
        check_status(8'h01, test_name);

        $display("PASS: all_flags_wc_1 tests completed");
    endtask

    // ===================================================================
    // Main test sequence
    // ===================================================================
    initial begin
        // Initialize
        clk_i = 1'b0;
        rst_i = 1'b1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 1'b0;
        dwb_ack_i = 1'b0;
        iwb_dat_i = 16'h0000;
        dwb_dat_i = 8'h00;

        // Initialize memories
        for (int i = 0; i < 1024; i++) imem[i] = 16'h0000;
        for (int i = 0; i < 4096; i++) dmem[i] = 8'h00;

        // Release reset
        wait_cycles(10);
        rst_i = 1'b0;
        wait_cycles(10);

        $display("============================================");
        $display("Starting REQ_STATUS_FLAGS Tests");
        $display("============================================");

        // Run all tests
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

        $display("==============================================");
        $display("PASS: [REQ_STATUS_FLAGS]");
        $display("==============================================");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_STATUS_FLAGS] Simulation timeout - tests took too long");
    end

endmodule
