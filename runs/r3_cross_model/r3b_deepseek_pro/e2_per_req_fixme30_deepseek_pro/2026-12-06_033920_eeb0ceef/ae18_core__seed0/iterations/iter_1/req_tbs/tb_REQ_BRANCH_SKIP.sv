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

    // Function to compute flags for addition
    function automatic logic [4:0] compute_add_flags(input logic [7:0] a, input logic [7:0] b);
        logic [8:0] sum;
        logic c, dc, z, ov, n;
        sum = {1'b0, a} + {1'b0, b};
        c = sum[8];
        dc = (a[3:0] + b[3:0]) > 4'hF;
        z = (sum[7:0] == 8'h00);
        ov = (a[7] == b[7]) && (sum[7] != a[7]);
        n = sum[7];
        return {c, dc, z, ov, n};
    endfunction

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

        init_mem();
        load_instr(0, {8'h0E, val1}); // MOVLW val1
        load_instr(1, {8'h0F, val2}); // ADDLW val2
        offset = 8'd1;
        load_instr(2, {branch_instr[15:8], offset});
        load_instr(3, 16'h0000); // NOP
        load_instr(4, 16'h0000); // target NOP
        reset_dut();

        done = 0;
        captured_pc = '0;
        cycle_count = 0;
        while (!done && cycle_count < 30) begin
            @(posedge clk_i);
            cycle_count = cycle_count + 1;
            if (iwb_stb_o && iwb_adr_o != 0 && iwb_adr_o != 1 && iwb_adr_o != 2) begin
                captured_pc = iwb_adr_o;
                done = 1;
            end
        end

        if (!done) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] Timeout waiting for %s", test_name);
        end

        if (expected_taken) begin
            if (captured_pc != 4) begin
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: Expected taken (PC=4), got PC=0x%0h", test_name, captured_pc);
            end
        end else begin
            if (captured_pc != 3) begin
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: Expected not taken (PC=3), got PC=0x%0h", test_name, captured_pc);
            end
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

        init_mem();
        load_instr(0, {8'h0E, w_val}); // MOVLW w_val
        load_instr(1, {8'h6E, file_addr}); // MOVWF file_addr
        load_instr(2, skip_instr);
        load_instr(3, 16'h0000); // NOP (might be skipped)
        load_instr(4, 16'h0000); // NOP (not skipped)
        reset_dut();

        done = 0;
        captured_pc = '0;
        cycle_count = 0;
        while (!done && cycle_count < 30) begin
            @(posedge clk_i);
            cycle_count = cycle_count + 1;
            if (iwb_stb_o && iwb_adr_o != 0 && iwb_adr_o != 1 && iwb_adr_o != 2) begin
                captured_pc = iwb_adr_o;
                done = 1;
            end
        end

        if (!done) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] Timeout waiting for %s", test_name);
        end

        if (expected_skip) begin
            if (captured_pc != 4) begin
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: Expected skip (PC=4), got PC=0x%0h", test_name, captured_pc);
            end
        end else begin
            if (captured_pc != 3) begin
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: Expected no skip (PC=3), got PC=0x%0h", test_name, captured_pc);
            end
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

        init_mem();
        load_instr(0, {8'h0E, val1}); // MOVLW val1
        load_instr(1, {8'h0F, val2}); // ADDLW val2
        load_instr(2, skip_instr);
        load_instr(3, 16'h0000);
        load_instr(4, 16'h0000);
        reset_dut();

        done = 0;
        captured_pc = '0;
        cycle_count = 0;
        while (!done && cycle_count < 30) begin
            @(posedge clk_i);
            cycle_count = cycle_count + 1;
            if (iwb_stb_o && iwb_adr_o != 0 && iwb_adr_o != 1 && iwb_adr_o != 2) begin
                captured_pc = iwb_adr_o;
                done = 1;
            end
        end

        if (!done) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] Timeout waiting for %s", test_name);
        end

        if (expected_skip) begin
            if (captured_pc != 4) begin
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: Expected skip (PC=4), got PC=0x%0h", test_name, captured_pc);
            end
        end else begin
            if (captured_pc != 3) begin
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: Expected no skip (PC=3), got PC=0x%0h", test_name, captured_pc);
            end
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

        init_mem();
        load_instr(0, {8'h0E, val1}); // MOVLW val1
        load_instr(1, {8'h0F, val2}); // ADDLW val2
        load_instr(2, {8'hB0, 8'hD8}); // BTFSC STATUS, 0 (C flag)
        load_instr(3, 16'h0000);
        load_instr(4, 16'h0000);
        reset_dut();

        done = 0;
        captured_pc = '0;
        cycle_count = 0;
        while (!done && cycle_count < 30) begin
            @(posedge clk_i);
            cycle_count = cycle_count + 1;
            if (iwb_stb_o && iwb_adr_o != 0 && iwb_adr_o != 1 && iwb_adr_o != 2) begin
                captured_pc = iwb_adr_o;
                done = 1;
            end
        end

        if (!done) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] Timeout waiting for %s", test_name);
        end

        if (expected_skip) begin
            if (captured_pc != 4) begin
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: Expected skip (PC=4), got PC=0x%0h", test_name, captured_pc);
            end
        end else begin
            if (captured_pc != 3) begin
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: Expected no skip (PC=3), got PC=0x%0h", test_name, captured_pc);
            end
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

        // Test BZ
        test_branch_condition(8'h00, 8'h00, 16'hE000, 1'b1, "bz_condition_true");
        test_branch_condition(8'h00, 8'h01, 16'hE000, 1'b0, "bz_condition_false");

        // Test BNZ
        test_branch_condition(8'h00, 8'h01, 16'hE100, 1'b1, "bnz_condition_true");
        test_branch_condition(8'h00, 8'h00, 16'hE100, 1'b0, "bnz_condition_false");

        // Test BC
        test_branch_condition(8'hFF, 8'h01, 16'hE200, 1'b1, "bc_condition_true");
        test_branch_condition(8'h00, 8'h00, 16'hE200, 1'b0, "bc_condition_false");

        // Test BNC
        test_branch_condition(8'h00, 8'h00, 16'hE300, 1'b1, "bnc_condition_true");
        test_branch_condition(8'hFF, 8'h01, 16'hE300, 1'b0, "bnc_condition_false");

        // Test BOV
        test_branch_condition(8'h80, 8'h80, 16'hE400, 1'b1, "bov_condition_true");
        test_branch_condition(8'h00, 8'h00, 16'hE400, 1'b0, "bov_condition_false");

        // Test BNOV
        test_branch_condition(8'h00, 8'h00, 16'hE500, 1'b1, "bnov_condition_true");
        test_branch_condition(8'h80, 8'h80, 16'hE500, 1'b0, "bnov_condition_false");

        // Test BN
        test_branch_condition(8'h80, 8'h00, 16'hE600, 1'b1, "bn_condition_true");
        test_branch_condition(8'h00, 8'h00, 16'hE600, 1'b0, "bn_condition_false");

        // Test BNN
        test_branch_condition(8'h00, 8'h00, 16'hE700, 1'b1, "bnn_condition_true");
        test_branch_condition(8'h80, 8'h00, 16'hE700, 1'b0, "bnn_condition_false");

        // Test skip_if_zero: TSTFSZ f (skip if f == 0)
        test_skip_condition(8'h00, 8'h20, {8'h66, 8'h20}, 1'b1, "skip_if_zero_true");
        test_skip_condition(8'h01, 8'h20, {8'h66, 8'h20}, 1'b0, "skip_if_zero_false");

        // Test skip_if_not_zero: DCFSNZ f (decrement f, skip if not zero)
        test_skip_condition(8'h02, 8'h20, {8'h4E, 8'h20}, 1'b1, "skip_if_not_zero_true");
        test_skip_condition(8'h01, 8'h20, {8'h4E, 8'h20}, 1'b0, "skip_if_not_zero_false");

        // Test skip_if_not_carry: BTFSC STATUS,0 (skip if C=0)
        test_skip_not_carry(8'h00, 8'h00, 1'b1, "skip_if_not_carry_true");
        test_skip_not_carry(8'hFF, 8'h01, 1'b0, "skip_if_not_carry_false");

        // Test skip_unconditional: CPFSEQ f with f == W (always skips)
        test_skip_condition(8'h55, 8'h20, {8'h61, 8'h20}, 1'b1, "skip_unconditional");

        // Test skip_if_bcc for BZ (Z=1): BTFSS STATUS,2
        test_skip_bcc(8'h00, 8'h00, {8'hBA, 8'hD8}, 1'b1, "skip_if_bcc_bz_true");
        test_skip_bcc(8'h00, 8'h01, {8'hBA, 8'hD8}, 1'b0, "skip_if_bcc_bz_false");

        // Test skip_if_bcc for BNZ (Z=0): BTFSC STATUS,2
        test_skip_bcc(8'h00, 8'h01, {8'hB2, 8'hD8}, 1'b1, "skip_if_bcc_bnz_true");
        test_skip_bcc(8'h00, 8'h00, {8'hB2, 8'hD8}, 1'b0, "skip_if_bcc_bnz_false");

        // Test skip_if_bcc for BC (C=1): BTFSS STATUS,0
        test_skip_bcc(8'hFF, 8'h01, {8'hB8, 8'hD8}, 1'b1, "skip_if_bcc_bc_true");
        test_skip_bcc(8'h00, 8'h00, {8'hB8, 8'hD8}, 1'b0, "skip_if_bcc_bc_false");

        // Test skip_if_bcc for BNC (C=0): BTFSC STATUS,0
        test_skip_bcc(8'h00, 8'h00, {8'hB0, 8'hD8}, 1'b1, "skip_if_bcc_bnc_true");
        test_skip_bcc(8'hFF, 8'h01, {8'hB0, 8'hD8}, 1'b0, "skip_if_bcc_bnc_false");

        // Test skip_if_bcc for BOV (OV=1): BTFSS STATUS,3
        test_skip_bcc(8'h80, 8'h80, {8'hBB, 8'hD8}, 1'b1, "skip_if_bcc_bov_true");
        test_skip_bcc(8'h00, 8'h00, {8'hBB, 8'hD8}, 1'b0, "skip_if_bcc_bov_false");

        // Test skip_if_bcc for BNOV (OV=0): BTFSC STATUS,3
        test_skip_bcc(8'h00, 8'h00, {8'hB3, 8'hD8}, 1'b1, "skip_if_bcc_bnov_true");
        test_skip_bcc(8'h80, 8'h80, {8'hB3, 8'hD8}, 1'b0, "skip_if_bcc_bnov_false");

        // Test skip_if_bcc for BN (N=1): BTFSS STATUS,4
        test_skip_bcc(8'h80, 8'h00, {8'hBC, 8'hD8}, 1'b1, "skip_if_bcc_bn_true");
        test_skip_bcc(8'h00, 8'h00, {8'hBC, 8'hD8}, 1'b0, "skip_if_bcc_bn_false");

        // Test skip_if_bcc for BNN (N=0): BTFSC STATUS,4
        test_skip_bcc(8'h00, 8'h00, {8'hB4, 8'hD8}, 1'b1, "skip_if_bcc_bnn_true");
        test_skip_bcc(8'h80, 8'h00, {8'hB4, 8'hD8}, 1'b0, "skip_if_bcc_bnn_false");

        $display("PASS: [REQ_BRANCH_SKIP]");
        $finish;
    end

endmodule
