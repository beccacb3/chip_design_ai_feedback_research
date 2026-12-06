`timescale 1ns / 1ps

module tb_omsp_register_file;

    // DUT outputs
    logic               cpuoff;
    logic               gie;
    logic               oscoff;
    logic [15:0]        pc_sw;
    logic               pc_sw_wr;
    logic [15:0]        reg_dest;
    logic [15:0]        reg_src;
    logic               scg1;
    logic [3:0]         status;

    // DUT inputs
    logic [3:0]         alu_stat;
    logic [3:0]         alu_stat_wr;
    logic               inst_bw;
    logic [15:0]        inst_dest;
    logic [15:0]        inst_src;
    logic               mclk;
    logic [15:0]        pc;
    logic               puc;
    logic [15:0]        reg_dest_val;
    logic               reg_dest_wr;
    logic               reg_pc_call;
    logic [15:0]        reg_sp_val;
    logic               reg_sp_wr;
    logic               reg_sr_wr;
    logic               reg_sr_clr;
    logic               reg_incr;

    // Expected state tracking
    logic [15:0]        exp_r0, exp_r1, exp_r2, exp_r3, exp_r4, exp_r5;
    logic [15:0]        exp_r6, exp_r7, exp_r8, exp_r9, exp_r10, exp_r11;
    logic [15:0]        exp_r12, exp_r13, exp_r14, exp_r15;
    logic [15:0]        exp_pc_sw;
    logic               exp_pc_sw_wr;
    logic [3:0]         exp_status;

    // Clock generation
    always #5 mclk = ~mclk;

    // DUT instantiation
    omsp_register_file dut (
        .cpuoff         (cpuoff),
        .gie            (gie),
        .oscoff         (oscoff),
        .pc_sw          (pc_sw),
        .pc_sw_wr       (pc_sw_wr),
        .reg_dest       (reg_dest),
        .reg_src        (reg_src),
        .scg1           (scg1),
        .status         (status),
        .alu_stat       (alu_stat),
        .alu_stat_wr    (alu_stat_wr),
        .inst_bw        (inst_bw),
        .inst_dest      (inst_dest),
        .inst_src       (inst_src),
        .mclk           (mclk),
        .pc             (pc),
        .puc            (puc),
        .reg_dest_val   (reg_dest_val),
        .reg_dest_wr    (reg_dest_wr),
        .reg_pc_call    (reg_pc_call),
        .reg_sp_val     (reg_sp_val),
        .reg_sp_wr      (reg_sp_wr),
        .reg_sr_wr      (reg_sr_wr),
        .reg_sr_clr     (reg_sr_clr),
        .reg_incr       (reg_incr)
    );

    // ============================================================
    // Helper tasks
    // ============================================================

    // Drive stimulus at negedge to avoid races with posedge sampling
    task automatic apply_stimulus();
        @(negedge mclk);
    endtask

    // Sample outputs after posedge when DUT state has updated
    task automatic wait_sample_edge();
        @(posedge mclk);
    endtask

    // Complete a full cycle: drive at negedge, sample at posedge, then
    // return to negedge for next stimulus
    task automatic finish_cycle();
        @(negedge mclk);
    endtask

    // Task to apply reset and initialize expected state
    task automatic apply_reset();
        puc <= 1'b1;
        apply_stimulus();
        wait_sample_edge();
        finish_cycle();
        puc <= 1'b0;
        apply_stimulus();
        wait_sample_edge();
        finish_cycle();
        // After reset, all registers should be 0
        exp_r0  = 16'h0000;
        exp_r1  = 16'h0000;
        exp_r2  = 16'h0000;
        exp_r3  = 16'h0000;
        exp_r4  = 16'h0000;
        exp_r5  = 16'h0000;
        exp_r6  = 16'h0000;
        exp_r7  = 16'h0000;
        exp_r8  = 16'h0000;
        exp_r9  = 16'h0000;
        exp_r10 = 16'h0000;
        exp_r11 = 16'h0000;
        exp_r12 = 16'h0000;
        exp_r13 = 16'h0000;
        exp_r14 = 16'h0000;
        exp_r15 = 16'h0000;
        exp_pc_sw = 16'h0000;
        exp_pc_sw_wr = 1'b0;
        exp_status = 4'b0000;
    endtask

    // Task to initialize inputs to neutral values
    task automatic init_inputs();
        alu_stat      <= 4'b0000;
        alu_stat_wr   <= 4'b0000;
        inst_bw       <= 1'b0;
        inst_dest     <= 16'h0000;
        inst_src      <= 16'h0000;
        pc            <= 16'h0000;
        reg_dest_val  <= 16'h0000;
        reg_dest_wr   <= 1'b0;
        reg_pc_call   <= 1'b0;
        reg_sp_val    <= 16'h0000;
        reg_sp_wr     <= 1'b0;
        reg_sr_wr     <= 1'b0;
        reg_sr_clr    <= 1'b0;
        reg_incr      <= 1'b0;
    endtask

    // Task to check register values via DUT outputs
    task automatic check_register(
        input [15:0] expected,
        input [15:0] actual,
        input string reg_name
    );
        if (expected !== actual) begin
            $fatal(1, "FAIL: %s mismatch. Expected 0x%04h, got 0x%04h",
                   reg_name, expected, actual);
        end
    endtask

    // Task to check status bits
    task automatic check_status(
        input [3:0] expected,
        input [3:0] actual
    );
        if (expected !== actual) begin
            $fatal(1, "FAIL: status mismatch. Expected 0x%01h, got 0x%01h",
                   expected, actual);
        end
    endtask

    // Task to check pc_sw
    task automatic check_pc_sw(
        input [15:0] expected_val,
        input logic   expected_wr
    );
        if (expected_val !== pc_sw) begin
            $fatal(1, "FAIL: pc_sw mismatch. Expected 0x%04h, got 0x%04h",
                   expected_val, pc_sw);
        end
        if (expected_wr !== pc_sw_wr) begin
            $fatal(1, "FAIL: pc_sw_wr mismatch. Expected %b, got %b",
                   expected_wr, pc_sw_wr);
        end
    endtask

    // Task to check special outputs (cpuoff, gie, oscoff, scg1)
    task automatic check_special_outputs(
        input logic exp_cpuoff,
        input logic exp_gie,
        input logic exp_oscoff,
        input logic exp_scg1
    );
        if (exp_cpuoff !== cpuoff) begin
            $fatal(1, "FAIL: cpuoff mismatch. Expected %b, got %b",
                   exp_cpuoff, cpuoff);
        end
        if (exp_gie !== gie) begin
            $fatal(1, "FAIL: gie mismatch. Expected %b, got %b",
                   exp_gie, gie);
        end
        if (exp_oscoff !== oscoff) begin
            $fatal(1, "FAIL: oscoff mismatch. Expected %b, got %b",
                   exp_oscoff, oscoff);
        end
        if (exp_scg1 !== scg1) begin
            $fatal(1, "FAIL: scg1 mismatch. Expected %b, got %b",
                   exp_scg1, scg1);
        end
    endtask

    // Function to get expected register value by index
    function automatic logic [15:0] get_exp_reg(input [3:0] idx);
        case (idx)
            4'd0:  get_exp_reg = exp_r0;
            4'd1:  get_exp_reg = exp_r1;
            4'd2:  get_exp_reg = exp_r2;
            4'd3:  get_exp_reg = exp_r3;
            4'd4:  get_exp_reg = exp_r4;
            4'd5:  get_exp_reg = exp_r5;
            4'd6:  get_exp_reg = exp_r6;
            4'd7:  get_exp_reg = exp_r7;
            4'd8:  get_exp_reg = exp_r8;
            4'd9:  get_exp_reg = exp_r9;
            4'd10: get_exp_reg = exp_r10;
            4'd11: get_exp_reg = exp_r11;
            4'd12: get_exp_reg = exp_r12;
            4'd13: get_exp_reg = exp_r13;
            4'd14: get_exp_reg = exp_r14;
            4'd15: get_exp_reg = exp_r15;
            default: get_exp_reg = 16'hxxxx;
        endcase
    endfunction

    // Function to set expected register value by index
    function automatic void set_exp_reg(input [3:0] idx, input [15:0] val);
        case (idx)
            4'd0:  exp_r0  = val;
            4'd1:  exp_r1  = val;
            4'd2:  exp_r2  = val;
            4'd3:  exp_r3  = val;
            4'd4:  exp_r4  = val;
            4'd5:  exp_r5  = val;
            4'd6:  exp_r6  = val;
            4'd7:  exp_r7  = val;
            4'd8:  exp_r8  = val;
            4'd9:  exp_r9  = val;
            4'd10: exp_r10 = val;
            4'd11: exp_r11 = val;
            4'd12: exp_r12 = val;
            4'd13: exp_r13 = val;
            4'd14: exp_r14 = val;
            4'd15: exp_r15 = val;
        endcase
    endfunction

    // Function to compute expected status from r2
    function automatic [3:0] compute_status_from_r2(input [15:0] r2_val);
        // status = {V, N, Z, C} = {r2[8], r2[2], r2[1], r2[0]}
        compute_status_from_r2 = {r2_val[8], r2_val[2], r2_val[1], r2_val[0]};
    endfunction

    // Function to compute expected special outputs from r2
    function automatic logic [3:0] compute_special_from_r2(input [15:0] r2_val);
        // {cpuoff, gie, oscoff, scg1} = {r2[4], r2[3], r2[5], r2[6]}
        compute_special_from_r2 = {r2_val[4], r2_val[3], r2_val[5], r2_val[6]};
    endfunction

    // Task to perform a register write and update expected state
    task automatic do_reg_write(
        input [3:0]  dest_idx,
        input [15:0] value,
        input logic   is_byte_op
    );
        logic [15:0] write_val;
        write_val = is_byte_op ? {8'h00, value[7:0]} : value;
        apply_stimulus();
        inst_dest    <= (1 << dest_idx);
        reg_dest_val <= value;
        reg_dest_wr  <= 1'b1;
        inst_bw      <= is_byte_op;
        wait_sample_edge();
        finish_cycle();
        inst_dest    <= 16'h0000;
        reg_dest_wr  <= 1'b0;
        inst_bw      <= 1'b0;
        // Update expected state
        if (dest_idx == 4'd0) begin
            // r0 is always pc, cannot be written directly
        end else if (dest_idx == 4'd2) begin
            // Status register write handled separately
        end else begin
            set_exp_reg(dest_idx, write_val);
        end
    endtask

    // Task to perform SP write
    task automatic do_sp_write(input [15:0] value);
        apply_stimulus();
        reg_sp_val <= value;
        reg_sp_wr  <= 1'b1;
        wait_sample_edge();
        finish_cycle();
        reg_sp_wr  <= 1'b0;
        exp_r1 <= value;
    endtask

    // Task to perform SR write
    task automatic do_sr_write(input [15:0] value);
        apply_stimulus();
        inst_dest    <= 16'h0004; // r2
        reg_dest_val <= value;
        reg_sr_wr    <= 1'b1;
        wait_sample_edge();
        finish_cycle();
        inst_dest    <= 16'h0000;
        reg_sr_wr    <= 1'b0;
        exp_r2     <= value;
        exp_status <= compute_status_from_r2(value);
    endtask

    // Task to perform register increment
    task automatic do_reg_incr(
        input [3:0]  src_idx,
        input logic   is_byte_op
    );
        logic [15:0] inc_val;
        logic [15:0] current_val;
        current_val = get_exp_reg(src_idx);
        inc_val = is_byte_op ? 16'd1 : 16'd2;
        apply_stimulus();
        inst_src  <= (1 << src_idx);
        inst_bw   <= is_byte_op;
        reg_incr  <= 1'b1;
        wait_sample_edge();
        finish_cycle();
        inst_src  <= 16'h0000;
        reg_incr  <= 1'b0;
        inst_bw   <= 1'b0;
        // Update expected state
        if (src_idx != 4'd0) begin
            set_exp_reg(src_idx, current_val + inc_val);
        end
    endtask

    // Task to check reg_dest and reg_src outputs
    task automatic check_reg_outputs(
        input [3:0] dest_idx,
        input [3:0] src_idx
    );
        logic [15:0] exp_dest_val;
        logic [15:0] exp_src_val;
        exp_dest_val = get_exp_reg(dest_idx);
        exp_src_val  = get_exp_reg(src_idx);
        // r0 always reflects pc
        if (dest_idx == 4'd0) exp_dest_val = pc;
        if (src_idx == 4'd0)  exp_src_val  = pc;
        check_register(exp_dest_val, reg_dest, $sformatf("reg_dest (r%0d)", dest_idx));
        check_register(exp_src_val, reg_src, $sformatf("reg_src (r%0d)", src_idx));
    endtask

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        // Initialize
        mclk = 1'b0;
        init_inputs();
        apply_reset();

        // Check reset state
        apply_stimulus();
        inst_dest <= 16'h0000;
        inst_src  <= 16'h0000;
        wait_sample_edge();
        check_register(16'h0000, reg_dest, "reg_dest after reset");
        check_register(16'h0000, reg_src, "reg_src after reset");
        check_status(4'b0000, status);
        check_special_outputs(1'b0, 1'b0, 1'b0, 1'b0);
        check_pc_sw(16'h0000, 1'b0);
        finish_cycle();

        $display("Reset test passed.");

        // ============================================================
        // Test 1: General purpose register write (word)
        // ============================================================
        $display("Test 1: GP register word write");
        do_reg_write(4'd4, 16'hABCD, 1'b0);
        apply_stimulus();
        inst_dest <= 16'h0010; // r4
        inst_src  <= 16'h0000;
        wait_sample_edge();
        check_reg_outputs(4'd4, 4'd0);
        check_register(16'hABCD, reg_dest, "r4 after word write");
        finish_cycle();
        inst_dest <= 16'h0000;
        inst_src  <= 16'h0000;

        // ============================================================
        // Test 2: General purpose register write (byte)
        // ============================================================
        $display("Test 2: GP register byte write");
        do_reg_write(4'd5, 16'h12FF, 1'b1);
        apply_stimulus();
        inst_dest <= 16'h0020; // r5
        inst_src  <= 16'h0000;
        wait_sample_edge();
        check_reg_outputs(4'd5, 4'd0);
        check_register(16'h00FF, reg_dest, "r5 after byte write");
        finish_cycle();
        inst_dest <= 16'h0000;
        inst_src  <= 16'h0000;

        // ============================================================
        // Test 3: Stack pointer write
        // ============================================================
        $display("Test 3: Stack pointer write");
        do_sp_write(16'h3FFE);
        apply_stimulus();
        inst_dest <= 16'h0002; // r1
        inst_src  <= 16'h0000;
        wait_sample_edge();
        check_reg_outputs(4'd1, 4'd0);
        check_register(16'h3FFE, reg_dest, "r1 (SP) after write");
        finish_cycle();
        inst_dest <= 16'h0000;
        inst_src  <= 16'h0000;

        // ============================================================
        // Test 4: Status register write (all status bits set)
        // ============================================================
        $display("Test 4: Status register write");
        // Write 0x018F:
        //   r2[0]=1 (C), r2[1]=1 (Z), r2[2]=1 (N), r2[3]=1 (GIE)
        //   r2[4]=0 (CPUOFF), r2[5]=0 (OSCOFF), r2[6]=1 (SCG1), r2[7]=1
        //   r2[8]=1 (V)
        // status = {V,N,Z,C} = {1,1,1,1} = 4'b1111
        // special = {cpuoff,gie,oscoff,scg1} = {0,1,0,1}
        do_sr_write(16'h018F);
        apply_stimulus();
        inst_dest <= 16'h0004; // r2
        inst_src  <= 16'h0000;
        wait_sample_edge();
        check_reg_outputs(4'd2, 4'd0);
        check_register(16'h018F, reg_dest, "r2 (SR) after write");
        check_status(4'b1111, status);
        check_special_outputs(1'b0, 1'b1, 1'b0, 1'b1);
        finish_cycle();
        inst_dest <= 16'h0000;
        inst_src <= 16'h0000;

        // ============================================================
        // Test 5: Status register clear
        // ============================================================
        $display("Test 5: Status register clear");
        apply_stimulus();
        reg_sr_clr <= 1'b1;
        wait_sample_edge();
        finish_cycle();
        reg_sr_clr <= 1'b0;
        exp_r2 <= 16'h0000;
        exp_status <= 4'b0000;
        apply_stimulus();
        inst_dest <= 16'h0004; // r2
        inst_src  <= 16'h0000;
        wait_sample_edge();
        check_reg_outputs(4'd2, 4'd0);
        check_register(16'h0000, reg_dest, "r2 after clear");
        check_status(4'b0000, status);
        check_special_outputs(1'b0, 1'b0, 1'b0, 1'b0);
        finish_cycle();
        inst_dest <= 16'h0000;
        inst_src  <= 16'h0000;

        // ============================================================
        // Test 6: ALU status update
        // ============================================================
        $display("Test 6: ALU status update");
        // First set SR to known value
        do_sr_write(16'h0000);
        // Now update specific status bits via ALU
        apply_stimulus();
        alu_stat    <= 4'b1010; // C=1, Z=0, N=1, V=0
        alu_stat_wr <= 4'b1111; // Update all
        reg_sr_wr   <= 1'b1;
        inst_dest   <= 16'h0004;
        wait_sample_edge();
        finish_cycle();
        alu_stat_wr <= 4'b0000;
        reg_sr_wr   <= 1'b0;
        inst_dest   <= 16'h0000;
        // status[0]=C, status[1]=Z, status[2]=N, status[3]=V
        // r2[0]=C, r2[1]=Z, r2[2]=N, r2[8]=V
        exp_r2[0] = alu_stat[0]; // C
        exp_r2[1] = alu_stat[1]; // Z
        exp_r2[2] = alu_stat[2]; // N
        exp_r2[8] = alu_stat[3]; // V
        exp_status = {alu_stat[3], alu_stat[2], alu_stat[1], alu_stat[0]};
        apply_stimulus();
        inst_dest <= 16'h0004;
        wait_sample_edge();
        check_register(exp_r2, reg_dest, "r2 after ALU update");
        check_status(exp_status, status);
        finish_cycle();
        inst_dest <= 16'h0000;

        // ============================================================
        // Test 7: Partial ALU status update
        // ============================================================
        $display("Test 7: Partial ALU status update");
        do_sr_write(16'h0000);
        apply_stimulus();
        alu_stat    <= 4'b1111;
        alu_stat_wr <= 4'b0011; // Only update C and Z
        reg_sr_wr   <= 1'b1;
        inst_dest   <= 16'h0004;
        wait_sample_edge();
        finish_cycle();
        alu_stat_wr <= 4'b0000;
        reg_sr_wr   <= 1'b0;
        inst_dest   <= 16'h0000;
        exp_r2[0] = 1'b1; // C updated
        exp_r2[1] = 1'b1; // Z updated
        exp_r2[2] = 1'b0; // N not updated
        exp_r2[8] = 1'b0; // V not updated
        exp_status = {1'b0, 1'b0, 1'b1, 1'b1};
        apply_stimulus();
        inst_dest <= 16'h0004;
        wait_sample_edge();
        check_register(exp_r2, reg_dest, "r2 after partial ALU update");
        check_status(exp_status, status);
        finish_cycle();
        inst_dest <= 16'h0000;

        // ============================================================
        // Test 8: Register increment (word)
        // ============================================================
        $display("Test 8: Register increment (word)");
        do_reg_write(4'd6, 16'h1000, 1'b0);
        do_reg_incr(4'd6, 1'b0);
        apply_stimulus();
        inst_dest <= 16'h0000;
        inst_src  <= 16'h0040; // r6
        wait_sample_edge();
        check_reg_outputs(4'd0, 4'd6);
        check_register(16'h1002, reg_src, "r6 after word increment");
        finish_cycle();
        inst_src <= 16'h0000;

        // ============================================================
        // Test 9: Register increment (byte)
        // ============================================================
        $display("Test 9: Register increment (byte)");
        do_reg_write(4'd7, 16'h2000, 1'b0);
        do_reg_incr(4'd7, 1'b1);
        apply_stimulus();
        inst_dest <= 16'h0000;
        inst_src  <= 16'h0080; // r7
        wait_sample_edge();
        check_reg_outputs(4'd0, 4'd7);
        check_register(16'h2001, reg_src, "r7 after byte increment");
        finish_cycle();
        inst_src <= 16'h0000;

        // ============================================================
        // Test 10: PC call operation
        // ============================================================
        $display("Test 10: PC call operation");
        // Set pc one full cycle before asserting reg_pc_call to ensure
        // the value is stable and sampled correctly by the DUT.
        apply_stimulus();
        pc          <= 16'h1234;
        reg_pc_call <= 1'b0;
        wait_sample_edge();
        finish_cycle();
        // Now assert reg_pc_call with pc already stable
        apply_stimulus();
        pc          <= 16'h1234;
        reg_pc_call <= 1'b1;
        wait_sample_edge();
        // pc_sw should reflect the PC value, pc_sw_wr should be asserted
        check_pc_sw(16'h1234, 1'b1);
        finish_cycle();
        reg_pc_call <= 1'b0;
        apply_stimulus();
        wait_sample_edge();
        // pc_sw_wr should deassert after one cycle
        check_pc_sw(16'h1234, 1'b0);
        finish_cycle();

        // ============================================================
        // Test 11: r0 always reflects PC
        // ============================================================
        $display("Test 11: r0 reflects PC");
        apply_stimulus();
        pc <= 16'hABCD;
        wait_sample_edge();
        finish_cycle();
        apply_stimulus();
        inst_dest <= 16'h0001; // Select r0 as dest
        inst_src  <= 16'h0001; // Select r0 as src
        wait_sample_edge();
        check_register(pc, reg_dest, "r0 (dest) reflects PC");
        check_register(pc, reg_src, "r0 (src) reflects PC");
        finish_cycle();
        inst_dest <= 16'h0000;
        inst_src  <= 16'h0000;

        // ============================================================
        // Test 12: Multiple register writes
        // ============================================================
        $display("Test 12: Multiple register writes");
        do_reg_write(4'd8, 16'hAAAA, 1'b0);
        do_reg_write(4'd9, 16'hBBBB, 1'b0);
        do_reg_write(4'd10, 16'hCCCC, 1'b0);
        apply_stimulus();
        inst_dest <= 16'h0100; // r8
        inst_src  <= 16'h0200; // r9
        wait_sample_edge();
        check_register(16'hAAAA, reg_dest, "r8 after multiple writes");
        check_register(16'hBBBB, reg_src, "r9 after multiple writes");
        finish_cycle();
        inst_dest <= 16'h0400; // r10
        inst_src  <= 16'h0000;
        apply_stimulus();
        wait_sample_edge();
        check_register(16'hCCCC, reg_dest, "r10 after multiple writes");
        finish_cycle();
        inst_dest <= 16'h0000;
        inst_src  <= 16'h0000;

        // ============================================================
        // Test 13: Special outputs from status register
        // ============================================================
        $display("Test 13: Special outputs from status register");
        // Write SR with specific bits set
        // cpuoff = r2[4], oscoff = r2[5], scg1 = r2[6], gie = r2[3]
        do_sr_write(16'h0008); // GIE=1
        apply_stimulus();
        wait_sample_edge();
        check_special_outputs(1'b0, 1'b1, 1'b0, 1'b0);
        finish_cycle();

        do_sr_write(16'h0010); // CPUOFF=1
        apply_stimulus();
        wait_sample_edge();
        check_special_outputs(1'b1, 1'b0, 1'b0, 1'b0);
        finish_cycle();

        do_sr_write(16'h0020); // OSCOFF=1
        apply_stimulus();
        wait_sample_edge();
        check_special_outputs(1'b0, 1'b0, 1'b1, 1'b0);
        finish_cycle();

        do_sr_write(16'h0040); // SCG1=1
        apply_stimulus();
        wait_sample_edge();
        check_special_outputs(1'b0, 1'b0, 1'b0, 1'b1);
        finish_cycle();

        do_sr_write(16'h0078); // All special bits
        apply_stimulus();
        wait_sample_edge();
        check_special_outputs(1'b1, 1'b1, 1'b1, 1'b1);
        finish_cycle();

        // ============================================================
        // Test 14: Simultaneous dest write and src read
        // ============================================================
        $display("Test 14: Simultaneous dest write and src read");
        do_reg_write(4'd11, 16'hDEAD, 1'b0);
        do_reg_write(4'd12, 16'hBEEF, 1'b0);
        apply_stimulus();
        inst_dest <= 16'h0800; // r11
        inst_src  <= 16'h1000; // r12
        wait_sample_edge();
        check_register(16'hDEAD, reg_dest, "r11 simultaneous");
        check_register(16'hBEEF, reg_src, "r12 simultaneous");
        finish_cycle();
        inst_dest <= 16'h0000;
        inst_src  <= 16'h0000;

        // ============================================================
        // Test 15: Write to r0 (should be ignored, r0 always PC)
        // ============================================================
        $display("Test 15: Write to r0 ignored");
        apply_stimulus();
        pc <= 16'h5555;
        wait_sample_edge();
        finish_cycle();
        do_reg_write(4'd0, 16'hFFFF, 1'b0);
        apply_stimulus();
        inst_dest <= 16'h0001; // r0
        wait_sample_edge();
        check_register(pc, reg_dest, "r0 still reflects PC after write attempt");
        finish_cycle();
        inst_dest <= 16'h0000;

        // ============================================================
        // Test 16: Increment r0 (should be ignored)
        // ============================================================
        $display("Test 16: Increment r0 ignored");
        apply_stimulus();
        pc <= 16'h1000;
        wait_sample_edge();
        finish_cycle();
        do_reg_incr(4'd0, 1'b0);
        apply_stimulus();
        inst_src <= 16'h0001; // r0
        wait_sample_edge();
        check_register(pc, reg_src, "r0 still reflects PC after increment attempt");
        finish_cycle();
        inst_src <= 16'h0000;

        // ============================================================
        // Test 17: Byte write to SR
        // ============================================================
        $display("Test 17: Byte write to SR");
        do_sr_write(16'h00FF); // Set all bits first
        apply_stimulus();
        inst_bw       <= 1'b1;
        reg_dest_val  <= 16'h1234;
        reg_sr_wr     <= 1'b1;
        inst_dest     <= 16'h0004;
        wait_sample_edge();
        finish_cycle();
        inst_bw       <= 1'b0;
        reg_sr_wr     <= 1'b0;
        inst_dest     <= 16'h0000;
        // Expected: upper byte zeroed, lower byte = 0x34
        exp_r2 <= 16'h0034;
        // status[0]=C=r2[0]=0, status[1]=Z=r2[1]=0, status[2]=N=r2[2]=1, status[3]=V=r2[8]=0
        exp_status = {1'b0, 1'b1, 1'b0, 1'b0};
        apply_stimulus();
        inst_dest <= 16'h0004;
        wait_sample_edge();
        check_register(exp_r2, reg_dest, "r2 after byte write");
        check_status(exp_status, status);
        finish_cycle();
        inst_dest <= 16'h0000;

        // ============================================================
        // Test 18: Corner case - all registers write/read
        // ============================================================
        $display("Test 18: All registers write/read");
        for (int i = 3; i < 16; i++) begin
            do_reg_write(i[3:0], 16'hA000 + i, 1'b0);
        end
        // Verify all
        for (int i = 3; i < 16; i++) begin
            apply_stimulus();
            inst_dest <= (1 << i);
            wait_sample_edge();
            check_register(16'hA000 + i, reg_dest, $sformatf("r%0d all-reg test", i));
            finish_cycle();
        end
        inst_dest <= 16'h0000;

        // ============================================================
        // Test 19: Reset during operation
        // ============================================================
        $display("Test 19: Reset during operation");
        do_reg_write(4'd13, 16'hBEEF, 1'b0);
        apply_reset();
        apply_stimulus();
        inst_dest <= 16'h2000; // r13
        wait_sample_edge();
        check_register(16'h0000, reg_dest, "r13 after reset");
        finish_cycle();
        inst_dest <= 16'h0000;

        // ============================================================
        // Test 20: PC switch write deassertion
        // ============================================================
        $display("Test 20: PC switch write deassertion");
        // Set pc one full cycle before asserting reg_pc_call
        apply_stimulus();
        pc          <= 16'hF000;
        reg_pc_call <= 1'b0;
        wait_sample_edge();
        finish_cycle();
        // Now assert reg_pc_call with pc already stable
        apply_stimulus();
        pc          <= 16'hF000;
        reg_pc_call <= 1'b1;
        wait_sample_edge();
        check_pc_sw(16'hF000, 1'b1);
        finish_cycle();
        reg_pc_call <= 1'b0;
        apply_stimulus();
        wait_sample_edge();
        check_pc_sw(16'hF000, 1'b0);
        finish_cycle();

        // ============================================================
        // All tests passed
        // ============================================================
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
