// Testbench for REQ_PROGRAM_COUNTER
// Verifies PC update behaviors: increment, return, near/far branch,
// reset, ISRH, ISRL, BCC, and write via PCL SFR.
// Uses Icarus Verilog compatible constructs.

`timescale 1ns / 1ps

module tb_REQ_PROGRAM_COUNTER;

    // DUT parameters (matching defaults from specification)
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT signals
    logic clk_i;
    logic rst_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;

    wire wb_clk_o;
    wire wb_rst_o;
    wire [ISIZ-1:0] iwb_adr_o;
    wire [15:0] iwb_dat_o;
    wire iwb_stb_o;
    wire iwb_we_o;
    wire [1:0] iwb_sel_o;
    wire [DSIZ-1:0] dwb_adr_o;
    wire [7:0] dwb_dat_o;
    wire dwb_stb_o;
    wire dwb_we_o;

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
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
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

    // Clock generation: 100MHz (10ns period)
    always #5 clk_i = ~clk_i;

    // Internal DUT state addresses (from specification parameters)
    localparam [15:0] aPCL     = 16'hFFF9;
    localparam [15:0] aPCLATH  = 16'hFFFA;
    localparam [15:0] aPCLATU  = 16'hFFFB;
    localparam [15:0] aSTKPTR  = 16'hFFFC;
    localparam [15:0] aTOSL    = 16'hFFFD;
    localparam [15:0] aTOSH    = 16'hFFFE;
    localparam [15:0] aTOSU    = 16'hFFFF;
    localparam [15:0] aSTATUS  = 16'hFFD8;
    localparam [15:0] aWREG    = 16'hFFE8;
    localparam [15:0] aBSR     = 16'hFFE0;

    // Instruction memory model (20-bit address space, 16-bit words)
    logic [15:0] imem [0:(2**ISIZ)-1];

    // Data memory model (8-bit, 12-bit address space)
    logic [7:0] dmem [0:(2**DSIZ)-1];

    // =====================================================================
    // Opcode construction functions (all inputs, return single 16-bit word)
    // =====================================================================

    // GOTO: returns word0 (low word), word1 is separate
    function automatic logic [15:0] build_goto_lo(input [19:0] addr);
        build_goto_lo = {4'hE, 4'hF, addr[7:0]};
    endfunction

    function automatic logic [15:0] build_goto_hi(input [19:0] addr);
        build_goto_hi = {4'hF, addr[19:8]};
    endfunction

    // CALL: returns word0 (low word), word1 is separate
    function automatic logic [15:0] build_call_lo(input [19:0] addr);
        build_call_lo = {4'hE, 4'hC, addr[7:0]};
    endfunction

    function automatic logic [15:0] build_call_hi(input [19:0] addr);
        build_call_hi = {4'hF, addr[19:8]};
    endfunction

    // BRA: relative branch, 1 word
    function automatic logic [15:0] build_bra(input [11:0] offset);
        build_bra = {4'hD, offset};
    endfunction

    // Conditional branch: BZ, BNZ, BC, BNC, BOV, BNOV, BN, BNN
    function automatic logic [15:0] build_bcc(input [2:0] cond, input [7:0] offset);
        logic [15:0] result;
        result = {3'b110, cond, 2'b00, offset};
        return result;
    endfunction

    // MOVWF to PCL (write to PCL SFR at 0xFF9)
    function automatic logic [15:0] build_movwf_pcl;
        build_movwf_pcl = {6'h6E, 1'b0, 9'h009};
    endfunction

    // MOVLW: load literal to WREG
    function automatic logic [15:0] build_movlw(input [7:0] lit);
        build_movlw = {8'h0E, lit};
    endfunction

    // MOVWF to PCLATH (0xFFA)
    function automatic logic [15:0] build_movwf_pclath;
        build_movwf_pclath = {6'h6E, 1'b0, 9'h00A};
    endfunction

    // MOVWF to PCLATU (0xFFB)
    function automatic logic [15:0] build_movwf_pclatu;
        build_movwf_pclatu = {6'h6E, 1'b0, 9'h00B};
    endfunction

    // RETURN
    function automatic logic [15:0] build_return;
        build_return = 16'h0012;
    endfunction

    // RETFIE
    function automatic logic [15:0] build_retfie;
        build_retfie = 16'h0010;
    endfunction

    // NOP
    function automatic logic [15:0] build_nop;
        build_nop = 16'h0000;
    endfunction

    // MOVWF to STATUS (0xFD8)
    function automatic logic [15:0] build_movwf_status;
        build_movwf_status = {6'h6E, 1'b0, 9'h1D8};
    endfunction

    // =====================================================================
    // Tasks
    // =====================================================================

    // Task to reset DUT and initialize testbench state
    task automatic reset_dut;
        integer i;
        rst_i = 1'b1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 1'b0;
        dwb_ack_i = 1'b0;
        iwb_dat_i = 16'h0000;
        dwb_dat_i = 8'h00;
        // Clear memories
        for (i = 0; i < 2**ISIZ; i = i + 1) imem[i] = 16'h0000;
        for (i = 0; i < 2**DSIZ; i = i + 1) dmem[i] = 8'h00;
        // Apply reset for several cycles
        repeat(10) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(5) @(posedge clk_i);
    endtask

    // Task to program instruction memory at a given address
    task automatic program_imem(input [19:0] addr, input [15:0] data);
        imem[addr] = data;
    endtask

    // Task to program data memory (for SFR writes)
    task automatic program_dmem(input [11:0] addr, input [7:0] data);
        dmem[addr] = data;
    endtask

    // Wishbone I-side response task: respond to iwb_stb_o with ack and data from imem
    task automatic iwb_respond;
        // Wait for strobe
        while (!iwb_stb_o) @(posedge clk_i);
        // Provide data and ack after one cycle (to avoid race)
        @(negedge clk_i);
        iwb_dat_i = imem[iwb_adr_o];
        iwb_ack_i = 1'b1;
        @(negedge clk_i);
        iwb_ack_i = 1'b0;
    endtask

    // Wishbone D-side response task: respond to dwb_stb_o with ack and data from dmem
    task automatic dwb_respond;
        while (!dwb_stb_o) @(posedge clk_i);
        @(negedge clk_i);
        if (dwb_we_o) begin
            // Write to data memory
            dmem[dwb_adr_o] = dwb_dat_o;
        end else begin
            // Read from data memory
            dwb_dat_i = dmem[dwb_adr_o];
        end
        dwb_ack_i = 1'b1;
        @(negedge clk_i);
        dwb_ack_i = 1'b0;
    endtask

    // Task to run the DUT for N instruction fetches, handling Wishbone responses
    task automatic run_instructions(input int count);
        integer i;
        for (i = 0; i < count; i = i + 1) begin
            fork
                begin
                    iwb_respond;
                end
                begin
                    dwb_respond;
                end
            join
        end
    endtask

    // Task to sample the current PC from the DUT by observing iwb_adr_o during fetch
    task automatic sample_pc(output logic [19:0] pc);
        // Wait for a fetch strobe
        while (!iwb_stb_o) @(posedge clk_i);
        pc = iwb_adr_o;
        // Wait for ack to complete the cycle
        @(posedge clk_i);
    endtask

    // Task to set expected PC and verify after some cycles
    task automatic check_pc(input logic [19:0] exp_pc, input string reason);
        logic [19:0] actual_pc;
        // Run a few cycles to let the PC update
        run_instructions(1);
        sample_pc(actual_pc);
        if (actual_pc !== exp_pc) begin
            $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] %s: Expected PC=0x%05X, got 0x%05X", reason, exp_pc, actual_pc);
        end
    endtask

    // =====================================================================
    // Test scenarios
    // =====================================================================

    // 1. pc_reset: After reset, PC should be 0x00000
    task automatic test_pc_reset;
        logic [19:0] pc;
        reset_dut;
        // After reset, the core should start fetching from reset vector (0x00000)
        sample_pc(pc);
        if (pc !== 20'h00000) begin
            $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] pc_reset: Expected PC=0x00000 after reset, got 0x%05X", pc);
        end
        $display("PASS: pc_reset");
    endtask

    // 2. pc_increment: PC increments by 2 for normal instructions (16-bit words)
    task automatic test_pc_increment;
        logic [19:0] pc;
        reset_dut;
        // Program a sequence of NOPs at 0x00000, 0x00002, 0x00004
        program_imem(20'h00000, build_nop());
        program_imem(20'h00002, build_nop());
        program_imem(20'h00004, build_nop());
        // Run first instruction
        run_instructions(1);
        sample_pc(pc);
        if (pc !== 20'h00002) begin
            $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] pc_increment: After first NOP, expected PC=0x00002, got 0x%05X", pc);
        end
        // Run second instruction
        run_instructions(1);
        sample_pc(pc);
        if (pc !== 20'h00004) begin
            $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] pc_increment: After second NOP, expected PC=0x00004, got 0x%05X", pc);
        end
        $display("PASS: pc_increment");
    endtask

    // 3. pc_near_branch: BRA (relative branch)
    task automatic test_pc_near_branch;
        logic [19:0] pc;
        logic [15:0] goto_w0, goto_w1;
        reset_dut;
        // Program a BRA at 0x00000 to jump forward by 4 words (offset = 4)
        program_imem(20'h00000, build_bra(12'h004));
        // Target at 0x00000 + 2 + 4*2 = 0x0000A
        program_imem(20'h0000A, build_nop());
        // Run the BRA
        run_instructions(1);
        sample_pc(pc);
        if (pc !== 20'h0000A) begin
            $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] pc_near_branch: Expected PC=0x0000A after BRA, got 0x%05X", pc);
        end
        // Also test backward branch
        reset_dut;
        program_imem(20'h00010, build_bra(12'hFFC)); // offset = -4 (0xFFC) -> target = 0x00010 + 2 - 8 = 0x0000A
        program_imem(20'h0000A, build_nop());
        // Set PC to 0x00010 by using GOTO
        goto_w0 = build_goto_lo(20'h00010);
        goto_w1 = build_goto_hi(20'h00010);
        program_imem(20'h00000, goto_w0);
        program_imem(20'h00002, goto_w1);
        run_instructions(2); // Execute GOTO (2 words)
        sample_pc(pc);
        if (pc !== 20'h00010) begin
            $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] pc_near_branch: GOTO setup failed, PC=0x%05X", pc);
        end
        // Now execute BRA backward
        run_instructions(1);
        sample_pc(pc);
        if (pc !== 20'h0000A) begin
            $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] pc_near_branch: Expected PC=0x0000A after backward BRA, got 0x%05X", pc);
        end
        $display("PASS: pc_near_branch");
    endtask

    // 4. pc_far_branch: GOTO (far branch)
    task automatic test_pc_far_branch;
        logic [19:0] pc;
        logic [15:0] w0, w1;
        reset_dut;
        // Program GOTO to 0x12345
        w0 = build_goto_lo(20'h12345);
        w1 = build_goto_hi(20'h12345);
        program_imem(20'h00000, w0);
        program_imem(20'h00002, w1);
        program_imem(20'h12345, build_nop());
        // Execute GOTO (2 words)
        run_instructions(2);
        sample_pc(pc);
        if (pc !== 20'h12345) begin
            $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] pc_far_branch: Expected PC=0x12345 after GOTO, got 0x%05X", pc);
        end
        $display("PASS: pc_far_branch");
    endtask

    // 5. pc_return: RETURN from subroutine
    task automatic test_pc_return;
        logic [19:0] pc;
        logic [15:0] cw0, cw1;
        reset_dut;
        // Set up a CALL to 0x00100, then RETURN
        cw0 = build_call_lo(20'h00100);
        cw1 = build_call_hi(20'h00100);
        program_imem(20'h00000, cw0);
        program_imem(20'h00002, cw1);
        // At 0x00100, place RETURN
        program_imem(20'h00100, build_return());
        // After RETURN, should go to instruction after CALL (0x00004)
        program_imem(20'h00004, build_nop());
        // Execute CALL (2 words) + RETURN (1 word)
        run_instructions(3);
        sample_pc(pc);
        if (pc !== 20'h00004) begin
            $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] pc_return: Expected PC=0x00004 after RETURN, got 0x%05X", pc);
        end
        $display("PASS: pc_return");
    endtask

    // 6. pc_isrl: Low-priority interrupt vector (0x000018)
    task automatic test_pc_isrl;
        logic [19:0] pc;
        reset_dut;
        // Enable low-priority interrupt by setting inte_i[6]
        inte_i[6] = 1'b1;
        inte_i[7] = 1'b0;
        // Program normal execution at 0x00000
        program_imem(20'h00000, build_nop());
        program_imem(20'h00002, build_nop());
        // Program ISR at low-priority vector 0x000018
        program_imem(20'h00018, build_retfie());
        // Run a few instructions, then assert low-priority interrupt
        run_instructions(1);
        sample_pc(pc);
        if (pc !== 20'h00002) begin
            $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] pc_isrl: Pre-interrupt PC should be 0x00002, got 0x%05X", pc);
        end
        // Assert int_i[0] for low-priority
        int_i[0] = 1'b1;
        // Run to handle interrupt (the core should vector to 0x000018)
        repeat(5) run_instructions(1);
        sample_pc(pc);
        if (pc !== 20'h00018) begin
            $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] pc_isrl: Expected PC=0x00018 for low-priority ISR, got 0x%05X", pc);
        end
        // Clear interrupt
        int_i[0] = 1'b0;
        // Execute RETFIE, should return to 0x00002 (or 0x00004 depending on context save)
        run_instructions(1);
        sample_pc(pc);
        // After RETFIE, PC should be the return address (typically the next instruction after the interrupted one)
        if (pc === 20'h00018) begin
            $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] pc_isrl: After RETFIE, PC should not still be 0x00018");
        end
        $display("PASS: pc_isrl");
    endtask

    // 7. pc_isrh: High-priority interrupt vector (0x000008)
    task automatic test_pc_isrh;
        logic [19:0] pc;
        reset_dut;
        // Enable high-priority interrupt
        inte_i[7] = 1'b1;
        inte_i[6] = 1'b0;
        // Program normal execution
        program_imem(20'h00000, build_nop());
        program_imem(20'h00002, build_nop());
        // Program ISR at high-priority vector 0x000008
        program_imem(20'h00008, build_retfie());
        // Run a few instructions
        run_instructions(1);
        sample_pc(pc);
        if (pc !== 20'h00002) begin
            $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] pc_isrh: Pre-interrupt PC should be 0x00002, got 0x%05X", pc);
        end
        // Assert high-priority interrupt (int_i[1])
        int_i[1] = 1'b1;
        repeat(5) run_instructions(1);
        sample_pc(pc);
        if (pc !== 20'h00008) begin
            $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] pc_isrh: Expected PC=0x00008 for high-priority ISR, got 0x%05X", pc);
        end
        int_i[1] = 1'b0;
        run_instructions(1);
        sample_pc(pc);
        if (pc === 20'h00008) begin
            $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] pc_isrh: After RETFIE, PC should not still be 0x00008");
        end
        $display("PASS: pc_isrh");
    endtask

    // 8. pc_bcc: Conditional branch (BZ, BNZ, BC, etc.)
    task automatic test_pc_bcc;
        logic [19:0] pc;
        // Test BZ (branch if zero)
        reset_dut;
        // Set Z flag in STATUS by writing to WREG then STATUS
        // Z flag is bit 2 of STATUS
        program_imem(20'h00000, build_movlw(8'h04));
        program_imem(20'h00002, build_movwf_status());
        // Now BZ should branch
        program_imem(20'h00004, build_bcc(3'b000, 8'h04)); // BZ offset=4 -> target = 0x00004 + 2 + 8 = 0x0000E
        program_imem(20'h00006, build_nop()); // fall-through
        program_imem(20'h0000E, build_nop()); // target
        // Execute MOVLW, MOVWF, then BZ
        run_instructions(3);
        sample_pc(pc);
        if (pc !== 20'h0000E) begin
            $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] pc_bcc: BZ with Z=1 should branch to 0x0000E, got 0x%05X", pc);
        end

        // Test BNZ (branch if not zero)
        reset_dut;
        // Clear Z flag (write 0x00 to STATUS)
        program_imem(20'h00000, build_movlw(8'h00));
        program_imem(20'h00002, build_movwf_status());
        // BNZ should branch
        program_imem(20'h00004, build_bcc(3'b001, 8'h04)); // BNZ offset=4 -> target = 0x0000E
        program_imem(20'h00006, build_nop());
        program_imem(20'h0000E, build_nop());
        run_instructions(3);
        sample_pc(pc);
        if (pc !== 20'h0000E) begin
            $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] pc_bcc: BNZ with Z=0 should branch to 0x0000E, got 0x%05X", pc);
        end

        // Test BC (branch if carry)
        reset_dut;
        // Set C flag (bit 0 of STATUS)
        program_imem(20'h00000, build_movlw(8'h01));
        program_imem(20'h00002, build_movwf_status());
        program_imem(20'h00004, build_bcc(3'b010, 8'h04)); // BC offset=4
        program_imem(20'h00006, build_nop());
        program_imem(20'h0000E, build_nop());
        run_instructions(3);
        sample_pc(pc);
        if (pc !== 20'h0000E) begin
            $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] pc_bcc: BC with C=1 should branch to 0x0000E, got 0x%05X", pc);
        end

        // Test BNC (branch if not carry)
        reset_dut;
        program_imem(20'h00000, build_movlw(8'h00));
        program_imem(20'h00002, build_movwf_status());
        program_imem(20'h00004, build_bcc(3'b011, 8'h04)); // BNC offset=4
        program_imem(20'h00006, build_nop());
        program_imem(20'h0000E, build_nop());
        run_instructions(3);
        sample_pc(pc);
        if (pc !== 20'h0000E) begin
            $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] pc_bcc: BNC with C=0 should branch to 0x0000E, got 0x%05X", pc);
        end

        $display("PASS: pc_bcc");
    endtask

    // 9. pc_write_pcl: Writing to PCL SFR updates the PC
    task automatic test_pc_write_pcl;
        logic [19:0] pc;
        reset_dut;
        // Set PCLATH and PCLATU to desired high bytes
        // Write 0x12 to PCLATH, 0x03 to PCLATU
        program_imem(20'h00000, build_movlw(8'h12));
        program_imem(20'h00002, build_movwf_pclath());
        program_imem(20'h00004, build_movlw(8'h03));
        program_imem(20'h00006, build_movwf_pclatu());
        // Now write 0xAB to PCL (this should set PC = {PCLATU, PCLATH, PCL} = 0x0312AB)
        program_imem(20'h00008, build_movlw(8'hAB));
        program_imem(20'h0000A, build_movwf_pcl());
        // Target instruction at 0x0312AB
        program_imem(20'h312AB, build_nop());
        // Execute all instructions
        run_instructions(6);
        sample_pc(pc);
        if (pc !== 20'h312AB) begin
            $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] pc_write_pcl: Expected PC=0x312AB after writing PCL, got 0x%05X", pc);
        end
        $display("PASS: pc_write_pcl");
    endtask

    // =====================================================================
    // Main test sequence
    // =====================================================================
    initial begin
        clk_i = 1'b0;
        rst_i = 1'b1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 1'b0;
        dwb_ack_i = 1'b0;
        iwb_dat_i = 16'h0000;
        dwb_dat_i = 8'h00;

        // Wait for initial reset
        repeat(20) @(posedge clk_i);

        $display("Starting REQ_PROGRAM_COUNTER tests...");

        test_pc_reset;
        test_pc_increment;
        test_pc_near_branch;
        test_pc_far_branch;
        test_pc_return;
        test_pc_isrl;
        test_pc_isrh;
        test_pc_bcc;
        test_pc_write_pcl;

        $display("PASS: [REQ_PROGRAM_COUNTER]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] Timeout: simulation did not complete within 1ms");
    end

endmodule
