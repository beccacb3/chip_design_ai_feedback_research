`timescale 1ns / 1ps

module tb_REQ_BRANCH_SKIP;

    // DUT parameters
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

    // Clock generation
    always #5 clk_i = ~clk_i;

    // Instruction memory model
    logic [15:0] instr_mem [0:1023];
    logic [ISIZ-1:0] iwb_adr_prev;

    always_ff @(posedge clk_i) begin
        if (rst_i) begin
            iwb_ack_i <= 1'b0;
            iwb_dat_i <= 16'h0000;
            iwb_adr_prev <= '0;
        end else begin
            if (iwb_stb_o && !iwb_ack_i) begin
                iwb_ack_i <= 1'b1;
                iwb_dat_i <= instr_mem[iwb_adr_o[ISIZ-1:1]];
                iwb_adr_prev <= iwb_adr_o;
            end else if (iwb_ack_i && iwb_adr_o != iwb_adr_prev) begin
                iwb_ack_i <= 1'b0;
            end else if (iwb_ack_i && !iwb_stb_o) begin
                iwb_ack_i <= 1'b0;
            end
        end
    end

    // Data memory model
    logic [7:0] data_mem [0:4095];
    logic [DSIZ-1:0] dwb_adr_prev;

    always_ff @(posedge clk_i) begin
        if (rst_i) begin
            dwb_ack_i <= 1'b0;
            dwb_dat_i <= 8'h00;
            dwb_adr_prev <= '0;
        end else begin
            if (dwb_stb_o && !dwb_ack_i) begin
                dwb_ack_i <= 1'b1;
                if (!dwb_we_o) begin
                    dwb_dat_i <= data_mem[dwb_adr_o];
                end else begin
                    data_mem[dwb_adr_o] <= dwb_dat_o;
                end
                dwb_adr_prev <= dwb_adr_o;
            end else if (dwb_ack_i && dwb_adr_o != dwb_adr_prev) begin
                dwb_ack_i <= 1'b0;
            end else if (dwb_ack_i && !dwb_stb_o) begin
                dwb_ack_i <= 1'b0;
            end
        end
    end

    // Helper tasks
    task automatic load_instr(input int addr, input logic [15:0] instr);
        instr_mem[addr] = instr;
    endtask

    task automatic init_mem;
        integer i;
        for (i = 0; i < 1024; i++) begin
            instr_mem[i] = 16'h0000;
        end
        for (i = 0; i < 4096; i++) begin
            data_mem[i] = 8'h00;
        end
    endtask

    task automatic reset_dut;
        rst_i = 1'b1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 1'b0;
        dwb_ack_i = 1'b0;
        repeat(10) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(5) @(posedge clk_i);
    endtask

    // Wait for a specific number of clock cycles
    task automatic wait_cycles(input int n);
        repeat(n) @(posedge clk_i);
    endtask

    // Branch instruction encodings based on DUT parameters:
    // MXNPC_BCC = 3'o7, MXBCC_* condition codes
    // Branch opcode format: upper bits encode branch type and condition
    // Based on typical PIC18 encoding: BRA is 0xD000, BC is 0xE000 with condition in bits [10:8]
    // BZ  = 0xE000 (condition 0)
    // BNZ = 0xE100 (condition 1)
    // BC  = 0xE200 (condition 2)
    // BNC = 0xE300 (condition 3)
    // BOV = 0xE400 (condition 4)
    // BNOV= 0xE500 (condition 5)
    // BN  = 0xE600 (condition 6)
    // BNN = 0xE700 (condition 7)
    // The lower 8 bits are the signed offset

    // Task to test branch conditions
    task automatic test_branch_condition(
        input logic [7:0] val1,
        input logic [7:0] val2,
        input logic [15:0] branch_instr,
        input bit expected_taken,
        input string test_name
    );
        logic [7:0] offset;
        logic [ISIZ-1:0] captured_pc;
        integer cycle_count;
        bit done;
        logic [ISIZ-1:0] expected_pc;

        init_mem();
        // MOVLW val1
        load_instr(0, {8'h0E, val1});
        // ADDLW val2 (sets flags)
        load_instr(1, {8'h0F, val2});
        // Branch instruction with offset to reach address 4
        // PC after branch fetch is 2, target = 2 + 2 + offset = 4 => offset = 0
        // But branch offset is from next PC (PC+2 after fetching branch)
        // If branch at addr 2, next PC would be 4 (if 2-byte instructions)
        // Actually, instructions are 2 bytes, PC increments by 2 per instruction
        // PC after fetching branch at addr 2: next sequential is addr 4
        // To branch to addr 4: offset = 0 (branch to next instruction = no jump)
        // To branch to addr 6: offset = 2
        // Let's use offset = 2 to branch to addr 6 (skip one NOP)
        offset = 8'd2;
        load_instr(2, {branch_instr[15:8], offset});
        // NOP at addr 4 (sequential, executed if not taken)
        load_instr(4, 16'h0000);
        // NOP at addr 6 (branch target, executed if taken)
        load_instr(6, 16'h0000);
        reset_dut();

        done = 0;
        captured_pc = '0;
        cycle_count = 0;
        while (!done && cycle_count < 50) begin
            @(posedge clk_i);
            cycle_count = cycle_count + 1;
            // Capture PC when we see an instruction fetch beyond the branch
            if (iwb_stb_o && iwb_ack_i) begin
                if (iwb_adr_o == 4 || iwb_adr_o == 6) begin
                    captured_pc = iwb_adr_o;
                    done = 1;
                end
            end
        end

        if (!done) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] Timeout waiting for %s", test_name);
        end

        expected_pc = expected_taken ? 6 : 4;
        if (captured_pc != expected_pc) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: Expected PC=0x%0h, got PC=0x%0h", test_name, expected_pc, captured_pc);
        end
    endtask

    // Task to test skip conditions using file register operations
    task automatic test_skip_condition(
        input logic [7:0] w_val,
        input logic [7:0] file_addr,
        input logic [15:0] skip_instr,
        input bit expected_skip,
        input string test_name
    );
        logic [ISIZ-1:0] captured_pc;
        integer cycle_count;
        bit done;
        logic [ISIZ-1:0] expected_pc;

        init_mem();
        // MOVLW w_val
        load_instr(0, {8'h0E, w_val});
        // MOVWF file_addr
        load_instr(1, {8'h6E, file_addr});
        // Skip instruction
        load_instr(2, skip_instr);
        // NOP at addr 4 (executed if no skip)
        load_instr(4, 16'h0000);
        // NOP at addr 6 (executed if skip)
        load_instr(6, 16'h0000);
        reset_dut();

        done = 0;
        captured_pc = '0;
        cycle_count = 0;
        while (!done && cycle_count < 50) begin
            @(posedge clk_i);
            cycle_count = cycle_count + 1;
            if (iwb_stb_o && iwb_ack_i) begin
                if (iwb_adr_o == 4 || iwb_adr_o == 6) begin
                    captured_pc = iwb_adr_o;
                    done = 1;
                end
            end
        end

        if (!done) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] Timeout waiting for %s", test_name);
        end

        expected_pc = expected_skip ? 6 : 4;
        if (captured_pc != expected_pc) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: Expected PC=0x%0h, got PC=0x%0h", test_name, expected_pc, captured_pc);
        end
    endtask

    // Task to test skip_if_bcc conditions using bit test instructions
    task automatic test_skip_bcc(
        input logic [7:0] val1,
        input logic [7:0] val2,
        input logic [15:0] skip_instr,
        input bit expected_skip,
        input string test_name
    );
        logic [ISIZ-1:0] captured_pc;
        integer cycle_count;
        bit done;
        logic [ISIZ-1:0] expected_pc;

        init_mem();
        // MOVLW val1
        load_instr(0, {8'h0E, val1});
        // ADDLW val2 (sets flags)
        load_instr(1, {8'h0F, val2});
        // Skip instruction (BTFSS/BTFSC)
        load_instr(2, skip_instr);
        // NOP at addr 4 (executed if no skip)
        load_instr(4, 16'h0000);
        // NOP at addr 6 (executed if skip)
        load_instr(6, 16'h0000);
        reset_dut();

        done = 0;
        captured_pc = '0;
        cycle_count = 0;
        while (!done && cycle_count < 50) begin
            @(posedge clk_i);
            cycle_count = cycle_count + 1;
            if (iwb_stb_o && iwb_ack_i) begin
                if (iwb_adr_o == 4 || iwb_adr_o == 6) begin
                    captured_pc = iwb_adr_o;
                    done = 1;
                end
            end
        end

        if (!done) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] Timeout waiting for %s", test_name);
        end

        expected_pc = expected_skip ? 6 : 4;
        if (captured_pc != expected_pc) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: Expected PC=0x%0h, got PC=0x%0h", test_name, expected_pc, captured_pc);
        end
    endtask

    // Task to test skip_if_not_carry using BTFSC STATUS,0
    task automatic test_skip_not_carry(
        input logic [7:0] val1,
        input logic [7:0] val2,
        input bit expected_skip,
        input string test_name
    );
        logic [ISIZ-1:0] captured_pc;
        integer cycle_count;
        bit done;
        logic [ISIZ-1:0] expected_pc;

        init_mem();
        // MOVLW val1
        load_instr(0, {8'h0E, val1});
        // ADDLW val2 (sets flags)
        load_instr(1, {8'h0F, val2});
        // BTFSC STATUS, 0 (C flag) - skip if C=0
        load_instr(2, {8'hB0, 8'hD8});
        // NOP at addr 4 (executed if no skip)
        load_instr(4, 16'h0000);
        // NOP at addr 6 (executed if skip)
        load_instr(6, 16'h0000);
        reset_dut();

        done = 0;
        captured_pc = '0;
        cycle_count = 0;
        while (!done && cycle_count < 50) begin
            @(posedge clk_i);
            cycle_count = cycle_count + 1;
            if (iwb_stb_o && iwb_ack_i) begin
                if (iwb_adr_o == 4 || iwb_adr_o == 6) begin
                    captured_pc = iwb_adr_o;
                    done = 1;
                end
            end
        end

        if (!done) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] Timeout waiting for %s", test_name);
        end

        expected_pc = expected_skip ? 6 : 4;
        if (captured_pc != expected_pc) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: Expected PC=0x%0h, got PC=0x%0h", test_name, expected_pc, captured_pc);
        end
    endtask

    initial begin
        clk_i = 0;
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 0;
        dwb_ack_i = 0;
        init_mem();
        repeat(10) @(posedge clk_i);
        rst_i = 0;
        repeat(5) @(posedge clk_i);

        // ============================================
        // Test Branch Conditions
        // ============================================

        // Test BZ (branch if zero)
        // 0x00 + 0x00 = 0x00, Z=1 => branch taken
        test_branch_condition(8'h00, 8'h00, 16'hE000, 1'b1, "bz_condition_true");
        // 0x00 + 0x01 = 0x01, Z=0 => branch not taken
        test_branch_condition(8'h00, 8'h01, 16'hE000, 1'b0, "bz_condition_false");

        // Test BNZ (branch if not zero)
        // 0x00 + 0x01 = 0x01, Z=0 => branch taken
        test_branch_condition(8'h00, 8'h01, 16'hE100, 1'b1, "bnz_condition_true");
        // 0x00 + 0x00 = 0x00, Z=1 => branch not taken
        test_branch_condition(8'h00, 8'h00, 16'hE100, 1'b0, "bnz_condition_false");

        // Test BC (branch if carry)
        // 0xFF + 0x01 = 0x100, C=1 => branch taken
        test_branch_condition(8'hFF, 8'h01, 16'hE200, 1'b1, "bc_condition_true");
        // 0x00 + 0x00 = 0x00, C=0 => branch not taken
        test_branch_condition(8'h00, 8'h00, 16'hE200, 1'b0, "bc_condition_false");

        // Test BNC (branch if not carry)
        // 0x00 + 0x00 = 0x00, C=0 => branch taken
        test_branch_condition(8'h00, 8'h00, 16'hE300, 1'b1, "bnc_condition_true");
        // 0xFF + 0x01 = 0x100, C=1 => branch not taken
        test_branch_condition(8'hFF, 8'h01, 16'hE300, 1'b0, "bnc_condition_false");

        // Test BOV (branch if overflow)
        // 0x80 + 0x80 = 0x100 (signed: -128 + -128 = -256), OV=1 => branch taken
        test_branch_condition(8'h80, 8'h80, 16'hE400, 1'b1, "bov_condition_true");
        // 0x00 + 0x00 = 0x00, OV=0 => branch not taken
        test_branch_condition(8'h00, 8'h00, 16'hE400, 1'b0, "bov_condition_false");

        // Test BNOV (branch if not overflow)
        // 0x00 + 0x00 = 0x00, OV=0 => branch taken
        test_branch_condition(8'h00, 8'h00, 16'hE500, 1'b1, "bnov_condition_true");
        // 0x80 + 0x80 = 0x100, OV=1 => branch not taken
        test_branch_condition(8'h80, 8'h80, 16'hE500, 1'b0, "bnov_condition_false");

        // Test BN (branch if negative)
        // 0x80 + 0x00 = 0x80, N=1 => branch taken
        test_branch_condition(8'h80, 8'h00, 16'hE600, 1'b1, "bn_condition_true");
        // 0x00 + 0x00 = 0x00, N=0 => branch not taken
        test_branch_condition(8'h00, 8'h00, 16'hE600, 1'b0, "bn_condition_false");

        // Test BNN (branch if not negative)
        // 0x00 + 0x00 = 0x00, N=0 => branch taken
        test_branch_condition(8'h00, 8'h00, 16'hE700, 1'b1, "bnn_condition_true");
        // 0x80 + 0x00 = 0x80, N=1 => branch not taken
        test_branch_condition(8'h80, 8'h00, 16'hE700, 1'b0, "bnn_condition_false");

        // ============================================
        // Test Skip Conditions
        // ============================================

        // Test skip_if_zero: TSTFSZ f (skip if f == 0)
        // Write 0x00 to file 0x20, then TSTFSZ should skip
        test_skip_condition(8'h00, 8'h20, {8'h66, 8'h20}, 1'b1, "skip_if_zero_true");
        // Write 0x01 to file 0x20, then TSTFSZ should not skip
        test_skip_condition(8'h01, 8'h20, {8'h66, 8'h20}, 1'b0, "skip_if_zero_false");

        // Test skip_if_not_zero: DCFSNZ f (decrement f, skip if not zero)
        // Write 0x02 to file 0x20, decrement to 0x01 (not zero) => skip
        test_skip_condition(8'h02, 8'h20, {8'h4E, 8'h20}, 1'b1, "skip_if_not_zero_true");
        // Write 0x01 to file 0x20, decrement to 0x00 (zero) => no skip
        test_skip_condition(8'h01, 8'h20, {8'h4E, 8'h20}, 1'b0, "skip_if_not_zero_false");

        // Test skip_if_not_carry: BTFSC STATUS,0 (skip if C=0)
        // 0x00 + 0x00 = 0x00, C=0 => skip
        test_skip_not_carry(8'h00, 8'h00, 1'b1, "skip_if_not_carry_true");
        // 0xFF + 0x01 = 0x100, C=1 => no skip
        test_skip_not_carry(8'hFF, 8'h01, 1'b0, "skip_if_not_carry_false");

        // Test skip_unconditional: CPFSEQ f with f == W (skip if equal)
        // Write 0x55 to file 0x20, W=0x55, CPFSEQ should skip
        test_skip_condition(8'h55, 8'h20, {8'h61, 8'h20}, 1'b1, "skip_unconditional");

        // ============================================
        // Test skip_if_bcc conditions using BTFSS/BTFSC on STATUS
        // STATUS register at 0xFD8
        // Bit 0: C, Bit 1: DC, Bit 2: Z, Bit 3: OV, Bit 4: N
        // BTFSS f,b: skip if bit b of f is set (1)
        // BTFSC f,b: skip if bit b of f is clear (0)
        // ============================================

        // Test skip_if_bcc for BZ (Z=1): BTFSS STATUS,2
        // 0x00 + 0x00 = 0x00, Z=1 => skip
        test_skip_bcc(8'h00, 8'h00, {8'hBA, 8'hD8}, 1'b1, "skip_if_bcc_bz_true");
        // 0x00 + 0x01 = 0x01, Z=0 => no skip
        test_skip_bcc(8'h00, 8'h01, {8'hBA, 8'hD8}, 1'b0, "skip_if_bcc_bz_false");

        // Test skip_if_bcc for BNZ (Z=0): BTFSC STATUS,2
        // 0x00 + 0x01 = 0x01, Z=0 => skip
        test_skip_bcc(8'h00, 8'h01, {8'hB2, 8'hD8}, 1'b1, "skip_if_bcc_bnz_true");
        // 0x00 + 0x00 = 0x00, Z=1 => no skip
        test_skip_bcc(8'h00, 8'h00, {8'hB2, 8'hD8}, 1'b0, "skip_if_bcc_bnz_false");

        // Test skip_if_bcc for BC (C=1): BTFSS STATUS,0
        // 0xFF + 0x01 = 0x100, C=1 => skip
        test_skip_bcc(8'hFF, 8'h01, {8'hB8, 8'hD8}, 1'b1, "skip_if_bcc_bc_true");
        // 0x00 + 0x00 = 0x00, C=0 => no skip
        test_skip_bcc(8'h00, 8'h00, {8'hB8, 8'hD8}, 1'b0, "skip_if_bcc_bc_false");

        // Test skip_if_bcc for BNC (C=0): BTFSC STATUS,0
        // 0x00 + 0x00 = 0x00, C=0 => skip
        test_skip_bcc(8'h00, 8'h00, {8'hB0, 8'hD8}, 1'b1, "skip_if_bcc_bnc_true");
        // 0xFF + 0x01 = 0x100, C=1 => no skip
        test_skip_bcc(8'hFF, 8'h01, {8'hB0, 8'hD8}, 1'b0, "skip_if_bcc_bnc_false");

        // Test skip_if_bcc for BOV (OV=1): BTFSS STATUS,3
        // 0x80 + 0x80 = 0x100, OV=1 => skip
        test_skip_bcc(8'h80, 8'h80, {8'hBB, 8'hD8}, 1'b1, "skip_if_bcc_bov_true");
        // 0x00 + 0x00 = 0x00, OV=0 => no skip
        test_skip_bcc(8'h00, 8'h00, {8'hBB, 8'hD8}, 1'b0, "skip_if_bcc_bov_false");

        // Test skip_if_bcc for BNOV (OV=0): BTFSC STATUS,3
        // 0x00 + 0x00 = 0x00, OV=0 => skip
        test_skip_bcc(8'h00, 8'h00, {8'hB3, 8'hD8}, 1'b1, "skip_if_bcc_bnov_true");
        // 0x80 + 0x80 = 0x100, OV=1 => no skip
        test_skip_bcc(8'h80, 8'h80, {8'hB3, 8'hD8}, 1'b0, "skip_if_bcc_bnov_false");

        // Test skip_if_bcc for BN (N=1): BTFSS STATUS,4
        // 0x80 + 0x00 = 0x80, N=1 => skip
        test_skip_bcc(8'h80, 8'h00, {8'hBC, 8'hD8}, 1'b1, "skip_if_bcc_bn_true");
        // 0x00 + 0x00 = 0x00, N=0 => no skip
        test_skip_bcc(8'h00, 8'h00, {8'hBC, 8'hD8}, 1'b0, "skip_if_bcc_bn_false");

        // Test skip_if_bcc for BNN (N=0): BTFSC STATUS,4
        // 0x00 + 0x00 = 0x00, N=0 => skip
        test_skip_bcc(8'h00, 8'h00, {8'hB4, 8'hD8}, 1'b1, "skip_if_bcc_bnn_true");
        // 0x80 + 0x00 = 0x80, N=1 => no skip
        test_skip_bcc(8'h80, 8'h00, {8'hB4, 8'hD8}, 1'b0, "skip_if_bcc_bnn_false");

        $display("PASS: [REQ_BRANCH_SKIP]");
        $finish;
    end

endmodule
