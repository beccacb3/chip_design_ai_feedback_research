// Self-checking testbench for omsp_register_file
// Covers all requirement groups: REQ_RESET, REQ_DEST_REGISTER_WRITE,
// REQ_STACK_POINTER_WRITE, REQ_REGISTER_INCREMENT, REQ_STATUS_REGISTER_UPDATE,
// REQ_STATUS_OUTPUTS, REQ_SOURCE_READ, REQ_DESTINATION_READ, REQ_PC_SWITCH

`timescale 1ns / 1ps

module tb_omsp_register_file;

    // DUT outputs
    wire            cpuoff;
    wire            gie;
    wire            oscoff;
    wire [15:0]     pc_sw;
    wire            pc_sw_wr;
    wire [15:0]     reg_dest;
    wire [15:0]     reg_src;
    wire            scg1;
    wire [3:0]      status;

    // DUT inputs
    reg  [3:0]      alu_stat;
    reg  [3:0]      alu_stat_wr;
    reg             inst_bw;
    reg  [15:0]     inst_dest;
    reg  [15:0]     inst_src;
    reg             mclk;
    reg  [15:0]     pc;
    reg             puc;
    reg  [15:0]     reg_dest_val;
    reg             reg_dest_wr;
    reg             reg_pc_call;
    reg  [15:0]     reg_sp_val;
    reg             reg_sp_wr;
    reg             reg_sr_wr;
    reg             reg_sr_clr;
    reg             reg_incr;

    // Expected state tracking
    reg [15:0] exp_r [0:15];  // Expected register values
    reg [15:0] exp_pc_sw;
    reg        exp_pc_sw_wr;
    reg [3:0]  exp_status;
    reg        exp_cpuoff;
    reg        exp_gie;
    reg        exp_oscoff;
    reg        exp_scg1;

    // Test name string for reporting
    string test_name_str;

    // Clock generation
    always #5 mclk = ~mclk;

    // DUT instantiation
    omsp_register_file dut (
        .cpuoff     (cpuoff),
        .gie        (gie),
        .oscoff     (oscoff),
        .pc_sw      (pc_sw),
        .pc_sw_wr   (pc_sw_wr),
        .reg_dest   (reg_dest),
        .reg_src    (reg_src),
        .scg1       (scg1),
        .status     (status),
        .alu_stat   (alu_stat),
        .alu_stat_wr(alu_stat_wr),
        .inst_bw    (inst_bw),
        .inst_dest  (inst_dest),
        .inst_src   (inst_src),
        .mclk       (mclk),
        .pc         (pc),
        .puc        (puc),
        .reg_dest_val(reg_dest_val),
        .reg_dest_wr(reg_dest_wr),
        .reg_pc_call(reg_pc_call),
        .reg_sp_val (reg_sp_val),
        .reg_sp_wr  (reg_sp_wr),
        .reg_sr_wr  (reg_sr_wr),
        .reg_sr_clr (reg_sr_clr),
        .reg_incr   (reg_incr)
    );

    // Helper function: compute modified destination value
    function [15:0] compute_dest_val_in(input [15:0] val, input bw);
        reg [15:0] result;
        begin
            if (bw)
                result = {8'h00, val[7:0]};
            else
                result = val;
            compute_dest_val_in = result;
        end
    endfunction

    // Helper function: compute increment value
    function [15:0] compute_incr_val(input [15:0] src_val, input bw);
        reg [15:0] result;
        begin
            if (bw)
                result = src_val + 16'd1;
            else
                result = src_val + 16'd2;
            compute_incr_val = result;
        end
    endfunction

    // Helper function: get register index from one-hot
    function integer get_reg_idx(input [15:0] onehot);
        integer i;
        begin
            get_reg_idx = -1;
            for (i = 0; i < 16; i = i + 1) begin
                if (onehot[i]) begin
                    get_reg_idx = i;
                    return get_reg_idx;
                end
            end
        end
    endfunction

    // Task: apply reset
    task apply_reset;
        begin
            puc = 1'b1;
            @(posedge mclk);
            puc = 1'b0;
            // Update expected state after reset
            exp_r[0] = pc;  // r0 always reflects pc
            for (int i = 1; i < 16; i = i + 1)
                exp_r[i] = 16'h0000;
            exp_pc_sw = 16'h0000;
            exp_pc_sw_wr = 1'b0;
            exp_status = 4'b0000;
            exp_cpuoff = 1'b0;
            exp_gie = 1'b0;
            exp_oscoff = 1'b0;
            exp_scg1 = 1'b0;
        end
    endtask

    // Task: apply a clock cycle with given stimulus, then update expected state
    task apply_cycle(
        input [3:0]  a_alu_stat,
        input [3:0]  a_alu_stat_wr,
        input        a_inst_bw,
        input [15:0] a_inst_dest,
        input [15:0] a_inst_src,
        input [15:0] a_pc,
        input [15:0] a_reg_dest_val,
        input        a_reg_dest_wr,
        input        a_reg_pc_call,
        input [15:0] a_reg_sp_val,
        input        a_reg_sp_wr,
        input        a_reg_sr_wr,
        input        a_reg_sr_clr,
        input        a_reg_incr
    );
        begin
            // Drive inputs
            alu_stat    = a_alu_stat;
            alu_stat_wr = a_alu_stat_wr;
            inst_bw     = a_inst_bw;
            inst_dest   = a_inst_dest;
            inst_src    = a_inst_src;
            pc          = a_pc;
            reg_dest_val = a_reg_dest_val;
            reg_dest_wr = a_reg_dest_wr;
            reg_pc_call = a_reg_pc_call;
            reg_sp_val  = a_reg_sp_val;
            reg_sp_wr   = a_reg_sp_wr;
            reg_sr_wr   = a_reg_sr_wr;
            reg_sr_clr  = a_reg_sr_clr;
            reg_incr    = a_reg_incr;

            @(posedge mclk);

            // Update expected state
            update_expected_state(
                a_alu_stat, a_alu_stat_wr, a_inst_bw, a_inst_dest, a_inst_src,
                a_pc, a_reg_dest_val, a_reg_dest_wr, a_reg_pc_call,
                a_reg_sp_val, a_reg_sp_wr, a_reg_sr_wr, a_reg_sr_clr, a_reg_incr
            );
        end
    endtask

    // Task: update expected state based on inputs
    task update_expected_state(
        input [3:0]  a_alu_stat,
        input [3:0]  a_alu_stat_wr,
        input        a_inst_bw,
        input [15:0] a_inst_dest,
        input [15:0] a_inst_src,
        input [15:0] a_pc,
        input [15:0] a_reg_dest_val,
        input        a_reg_dest_wr,
        input        a_reg_pc_call,
        input [15:0] a_reg_sp_val,
        input        a_reg_sp_wr,
        input        a_reg_sr_wr,
        input        a_reg_sr_clr,
        input        a_reg_incr
    );
        integer dest_idx, src_idx;
        reg [15:0] dest_val_in;
        reg [15:0] incr_val;
        reg [4:0]  r2_nxt_bits;
        reg [3:0]  new_status_flags;
        reg        r2_wr_active;
        begin
            // r0 always tracks pc
            exp_r[0] = a_pc;

            // Determine destination and source indices
            dest_idx = get_reg_idx(a_inst_dest);
            if (a_reg_sr_clr)
                src_idx = 2;  // inst_src_in forces r2
            else
                src_idx = get_reg_idx(a_inst_src);

            // Compute dest_val_in
            dest_val_in = compute_dest_val_in(a_reg_dest_val, a_inst_bw);

            // Compute increment value
            if (src_idx >= 0 && src_idx < 16)
                incr_val = compute_incr_val(exp_r[src_idx], a_inst_bw);
            else
                incr_val = 16'h0000;

            // Handle destination register write
            if (a_reg_dest_wr && dest_idx >= 0 && dest_idx < 16) begin
                if (dest_idx == 1) begin
                    // Stack pointer: mask bit 0
                    exp_r[1] = {dest_val_in[15:1], 1'b0};
                end else begin
                    exp_r[dest_idx] = dest_val_in;
                end
            end else if (a_reg_sp_wr) begin
                // Stack pointer write (only if no dest write to r1)
                if (!(a_reg_dest_wr && dest_idx == 1)) begin
                    exp_r[1] = {a_reg_sp_val[15:1], 1'b0};
                end
            end else if (a_reg_incr && src_idx >= 0 && src_idx < 16) begin
                // Increment operation
                if (src_idx == 1) begin
                    // Stack pointer: mask bit 0 after increment
                    exp_r[1] = {incr_val[15:1], 1'b0};
                end else begin
                    exp_r[src_idx] = incr_val;
                end
            end

            // Handle status register (r2) update
            r2_wr_active = (a_reg_dest_wr && dest_idx == 2) || a_reg_sr_wr;
            if (a_reg_sr_clr) begin
                exp_r[2] = 16'h0000;
            end else begin
                // Determine new status flags
                new_status_flags = exp_r[2][3:0];  // Default: retain
                if (a_alu_stat_wr[0]) new_status_flags[0] = a_alu_stat[0]; // C
                if (a_alu_stat_wr[1]) new_status_flags[1] = a_alu_stat[1]; // Z
                if (a_alu_stat_wr[2]) new_status_flags[2] = a_alu_stat[2]; // N
                if (a_alu_stat_wr[3]) new_status_flags[3] = a_alu_stat[3]; // V

                // Determine upper bits [7:3]
                if (r2_wr_active)
                    r2_nxt_bits = dest_val_in[7:3];
                else
                    r2_nxt_bits = exp_r[2][7:3];

                // Assemble r2
                exp_r[2] = {exp_r[2][15:8], r2_nxt_bits, new_status_flags};
            end

            // Update expected status outputs
            exp_status = {exp_r[2][8], exp_r[2][2], exp_r[2][1], exp_r[2][0]};
            exp_gie    = exp_r[2][3];
            exp_cpuoff = exp_r[2][4];
            exp_oscoff = exp_r[2][5];
            exp_scg1   = exp_r[2][7];

            // Update expected pc_sw
            if ((a_reg_dest_wr && dest_idx == 0) || a_reg_pc_call) begin
                exp_pc_sw = dest_val_in;
                exp_pc_sw_wr = 1'b1;
            end else begin
                exp_pc_sw = 16'h0000;
                exp_pc_sw_wr = 1'b0;
            end
        end
    endtask

    // Task: check all outputs against expected state
    task check_outputs;
        input string test_name;
        integer s_idx, d_idx;
        begin
            // Check reg_src
            if (reg_sr_clr) begin
                if (reg_src !== exp_r[2]) begin
                    $fatal(1, "FAIL [%s]: reg_src mismatch with sr_clr. Expected %h, got %h",
                           test_name, exp_r[2], reg_src);
                end
            end else begin
                s_idx = get_reg_idx(inst_src);
                if (s_idx >= 0 && s_idx < 16) begin
                    if (reg_src !== exp_r[s_idx]) begin
                        $fatal(1, "FAIL [%s]: reg_src mismatch for r%0d. Expected %h, got %h",
                               test_name, s_idx, exp_r[s_idx], reg_src);
                    end
                end
            end

            // Check reg_dest
            d_idx = get_reg_idx(inst_dest);
            if (d_idx >= 0 && d_idx < 16) begin
                if (reg_dest !== exp_r[d_idx]) begin
                    $fatal(1, "FAIL [%s]: reg_dest mismatch for r%0d. Expected %h, got %h",
                           test_name, d_idx, exp_r[d_idx], reg_dest);
                end
            end

            // Check status outputs
            if (status !== exp_status) begin
                $fatal(1, "FAIL [%s]: status mismatch. Expected %b, got %b",
                       test_name, exp_status, status);
            end
            if (gie !== exp_gie) begin
                $fatal(1, "FAIL [%s]: gie mismatch. Expected %b, got %b",
                       test_name, exp_gie, gie);
            end
            if (cpuoff !== exp_cpuoff) begin
                $fatal(1, "FAIL [%s]: cpuoff mismatch. Expected %b, got %b",
                       test_name, exp_cpuoff, cpuoff);
            end
            if (oscoff !== exp_oscoff) begin
                $fatal(1, "FAIL [%s]: oscoff mismatch. Expected %b, got %b",
                       test_name, exp_oscoff, oscoff);
            end
            if (scg1 !== exp_scg1) begin
                $fatal(1, "FAIL [%s]: scg1 mismatch. Expected %b, got %b",
                       test_name, exp_scg1, scg1);
            end

            // Check pc_sw
            if (pc_sw !== exp_pc_sw) begin
                $fatal(1, "FAIL [%s]: pc_sw mismatch. Expected %h, got %h",
                       test_name, exp_pc_sw, pc_sw);
            end
            if (pc_sw_wr !== exp_pc_sw_wr) begin
                $fatal(1, "FAIL [%s]: pc_sw_wr mismatch. Expected %b, got %b",
                       test_name, exp_pc_sw_wr, pc_sw_wr);
            end
        end
    endtask

    // =========================================================================
    // Test procedures
    // =========================================================================

    initial begin
        // Initialize
        mclk = 1'b0;
        puc = 1'b0;
        alu_stat = 4'h0;
        alu_stat_wr = 4'h0;
        inst_bw = 1'b0;
        inst_dest = 16'h0000;
        inst_src = 16'h0000;
        pc = 16'h0000;
        reg_dest_val = 16'h0000;
        reg_dest_wr = 1'b0;
        reg_pc_call = 1'b0;
        reg_sp_val = 16'h0000;
        reg_sp_wr = 1'b0;
        reg_sr_wr = 1'b0;
        reg_sr_clr = 1'b0;
        reg_incr = 1'b0;

        // Initialize expected state
        for (int i = 0; i < 16; i = i + 1)
            exp_r[i] = 16'h0000;
        exp_pc_sw = 16'h0000;
        exp_pc_sw_wr = 1'b0;
        exp_status = 4'b0000;
        exp_cpuoff = 1'b0;
        exp_gie = 1'b0;
        exp_oscoff = 1'b0;
        exp_scg1 = 1'b0;

        // Apply reset
        apply_reset();
        test_name_str = "REQ_RESET_puc_asserted";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_RESET] puc_with_dest_write
        // =====================================================================
        // Write to r3, then assert puc
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0008,   // inst_dest = r3
            16'h0000,
            16'h1234,   // pc
            16'hABCD,   // reg_dest_val
            1'b1,       // reg_dest_wr
            1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_RESET_puc_with_dest_write_pre";
        check_outputs(test_name_str);
        // Now assert puc
        puc = 1'b1;
        @(posedge mclk);
        puc = 1'b0;
        // Update expected state after reset
        exp_r[0] = pc;
        for (int i = 1; i < 16; i = i + 1)
            exp_r[i] = 16'h0000;
        exp_pc_sw = 16'h0000;
        exp_pc_sw_wr = 1'b0;
        exp_status = 4'b0000;
        exp_cpuoff = 1'b0;
        exp_gie = 1'b0;
        exp_oscoff = 1'b0;
        exp_scg1 = 1'b0;
        test_name_str = "REQ_RESET_puc_with_dest_write";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_RESET] puc_with_sr_write
        // =====================================================================
        // Write to r2 (status register), then assert puc
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0004,   // inst_dest = r2
            16'h0000,
            16'h1234,   // pc
            16'h00FF,   // reg_dest_val
            1'b1,       // reg_dest_wr
            1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_RESET_puc_with_sr_write_pre";
        check_outputs(test_name_str);
        // Assert puc
        puc = 1'b1;
        @(posedge mclk);
        puc = 1'b0;
        exp_r[0] = pc;
        for (int i = 1; i < 16; i = i + 1)
            exp_r[i] = 16'h0000;
        exp_pc_sw = 16'h0000;
        exp_pc_sw_wr = 1'b0;
        exp_status = 4'b0000;
        exp_cpuoff = 1'b0;
        exp_gie = 1'b0;
        exp_oscoff = 1'b0;
        exp_scg1 = 1'b0;
        test_name_str = "REQ_RESET_puc_with_sr_write";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_DEST_REGISTER_WRITE] word_write_r1
        // =====================================================================
        apply_cycle(
            4'h0, 4'h0, 1'b0,       // word
            16'h0002,               // inst_dest = r1
            16'h0000,
            16'h0000,               // pc
            16'h1235,               // reg_dest_val (odd)
            1'b1,                   // reg_dest_wr
            1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_DEST_REGISTER_WRITE_word_write_r1";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_DEST_REGISTER_WRITE] byte_write_r1
        // =====================================================================
        apply_cycle(
            4'h0, 4'h0, 1'b1,       // byte
            16'h0002,               // inst_dest = r1
            16'h0000,
            16'h0000,               // pc
            16'h12AB,               // reg_dest_val
            1'b1,                   // reg_dest_wr
            1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_DEST_REGISTER_WRITE_byte_write_r1";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_DEST_REGISTER_WRITE] word_write_r3
        // =====================================================================
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0008,               // inst_dest = r3
            16'h0000,
            16'h0000,
            16'hDEAD,
            1'b1, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_DEST_REGISTER_WRITE_word_write_r3";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_DEST_REGISTER_WRITE] byte_write_r3
        // =====================================================================
        apply_cycle(
            4'h0, 4'h0, 1'b1,
            16'h0008,               // inst_dest = r3
            16'h0000,
            16'h0000,
            16'hBEEF,
            1'b1, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_DEST_REGISTER_WRITE_byte_write_r3";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_DEST_REGISTER_WRITE] word_write_r4 through r15
        // =====================================================================
        for (int i = 4; i <= 15; i = i + 1) begin
            apply_cycle(
                4'h0, 4'h0, 1'b0,
                16'h0001 << i,      // inst_dest = ri
                16'h0000,
                16'h0000,
                16'hA000 + i,       // unique value
                1'b1, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
            );
            test_name_str = $sformatf("REQ_DEST_REGISTER_WRITE_word_write_r%0d", i);
            check_outputs(test_name_str);
        end

        // =====================================================================
        // [REQ_DEST_REGISTER_WRITE] byte_write_r4 through r15
        // =====================================================================
        for (int i = 4; i <= 15; i = i + 1) begin
            apply_cycle(
                4'h0, 4'h0, 1'b1,
                16'h0001 << i,
                16'h0000,
                16'h0000,
                16'hB000 + i,
                1'b1, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
            );
            test_name_str = $sformatf("REQ_DEST_REGISTER_WRITE_byte_write_r%0d", i);
            check_outputs(test_name_str);
        end

        // =====================================================================
        // [REQ_DEST_REGISTER_WRITE] byte_write_nonzero_upper_byte
        // =====================================================================
        apply_cycle(
            4'h0, 4'h0, 1'b1,
            16'h0010,               // inst_dest = r4
            16'h0000,
            16'h0000,
            16'hFF55,               // upper byte should be zeroed
            1'b1, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_DEST_REGISTER_WRITE_byte_write_nonzero_upper_byte";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_DEST_REGISTER_WRITE] odd_stack_pointer_destination
        // =====================================================================
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0002,               // inst_dest = r1
            16'h0000,
            16'h0000,
            16'h1233,               // odd value, bit 0 should be masked
            1'b1, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_DEST_REGISTER_WRITE_odd_stack_pointer_destination";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_STACK_POINTER_WRITE] sp_write_active
        // =====================================================================
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0000,               // inst_dest = none
            16'h0000,
            16'h0000,
            16'h0000,
            1'b0,                   // reg_dest_wr = 0
            1'b0,
            16'h5678,               // reg_sp_val
            1'b1,                   // reg_sp_wr
            1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_STACK_POINTER_WRITE_sp_write_active";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_STACK_POINTER_WRITE] sp_write_odd_value
        // =====================================================================
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0000,
            16'h0000,
            16'h0000,
            16'h0000,
            1'b0, 1'b0,
            16'h5679,               // odd value
            1'b1, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_STACK_POINTER_WRITE_sp_write_odd_value";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_STACK_POINTER_WRITE] sp_write_with_increment
        // =====================================================================
        // First set r1 to a known value via sp write
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0000, 16'h0000, 16'h0000, 16'h0000,
            1'b0, 1'b0,
            16'h1000,
            1'b1, 1'b0, 1'b0, 1'b0
        );
        // Now increment r1 (word) while sp_wr is also active
        // sp_wr should take priority over increment
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0000,
            16'h0002,               // inst_src = r1
            16'h0000,
            16'h0000,
            1'b0, 1'b0,
            16'h2000,               // sp write value
            1'b1,                   // sp_wr active
            1'b0, 1'b0,
            1'b1                    // reg_incr active
        );
        test_name_str = "REQ_STACK_POINTER_WRITE_sp_write_with_increment";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_STACK_POINTER_WRITE] destination_write_priority
        // =====================================================================
        // dest write to r1 should take priority over sp_wr
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0002,               // inst_dest = r1
            16'h0000,
            16'h0000,
            16'hAAAA,               // dest write value
            1'b1,                   // reg_dest_wr
            1'b0,
            16'hBBBB,               // sp write value (should be ignored)
            1'b1,                   // sp_wr
            1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_STACK_POINTER_WRITE_destination_write_priority";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_REGISTER_INCREMENT] word_increment_r1
        // =====================================================================
        // Set r1 to known value first
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0002, 16'h0000, 16'h0000,
            16'h1000,
            1'b1, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        // Now increment r1 (word)
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0000,
            16'h0002,               // inst_src = r1
            16'h0000,
            16'h0000,
            1'b0, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0,
            1'b1                    // reg_incr
        );
        test_name_str = "REQ_REGISTER_INCREMENT_word_increment_r1";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_REGISTER_INCREMENT] byte_increment_r1
        // =====================================================================
        apply_cycle(
            4'h0, 4'h0, 1'b1,       // byte
            16'h0000,
            16'h0002,               // inst_src = r1
            16'h0000,
            16'h0000,
            1'b0, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0,
            1'b1
        );
        test_name_str = "REQ_REGISTER_INCREMENT_byte_increment_r1";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_REGISTER_INCREMENT] word_increment_r3 through r15
        // =====================================================================
        for (int i = 3; i <= 15; i = i + 1) begin
            // Set register to known value
            apply_cycle(
                4'h0, 4'h0, 1'b0,
                16'h0001 << i,
                16'h0000, 16'h0000,
                16'h0100 * i,
                1'b1, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
            );
            // Increment (word)
            apply_cycle(
                4'h0, 4'h0, 1'b0,
                16'h0000,
                16'h0001 << i,
                16'h0000, 16'h0000,
                1'b0, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0,
                1'b1
            );
            test_name_str = $sformatf("REQ_REGISTER_INCREMENT_word_increment_r%0d", i);
            check_outputs(test_name_str);
        end

        // =====================================================================
        // [REQ_REGISTER_INCREMENT] byte_increment_r3 through r15
        // =====================================================================
        for (int i = 3; i <= 15; i = i + 1) begin
            // Set register to known value
            apply_cycle(
                4'h0, 4'h0, 1'b0,
                16'h0001 << i,
                16'h0000, 16'h0000,
                16'h0100 * i,
                1'b1, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
            );
            // Increment (byte)
            apply_cycle(
                4'h0, 4'h0, 1'b1,
                16'h0000,
                16'h0001 << i,
                16'h0000, 16'h0000,
                1'b0, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0,
                1'b1
            );
            test_name_str = $sformatf("REQ_REGISTER_INCREMENT_byte_increment_r%0d", i);
            check_outputs(test_name_str);
        end

        // =====================================================================
        // [REQ_REGISTER_INCREMENT] word_increment_wraparound
        // =====================================================================
        // Set r3 to FFFE, increment by 2 should wrap to 0
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0008,               // r3
            16'h0000, 16'h0000,
            16'hFFFE,
            1'b1, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0000,
            16'h0008,               // inst_src = r3
            16'h0000, 16'h0000,
            1'b0, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0,
            1'b1
        );
        test_name_str = "REQ_REGISTER_INCREMENT_word_increment_wraparound";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_REGISTER_INCREMENT] byte_increment_wraparound
        // =====================================================================
        // Set r3 to 00FF, increment by 1 should wrap to 0100
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0008,               // r3
            16'h0000, 16'h0000,
            16'h00FF,
            1'b1, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        apply_cycle(
            4'h0, 4'h0, 1'b1,       // byte
            16'h0000,
            16'h0008,               // inst_src = r3
            16'h0000, 16'h0000,
            1'b0, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0,
            1'b1
        );
        test_name_str = "REQ_REGISTER_INCREMENT_byte_increment_wraparound";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_REGISTER_INCREMENT] increment_with_sr_clr
        // =====================================================================
        // Set r2 to known value
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0004,               // r2
            16'h0000, 16'h0000,
            16'h0055,
            1'b1, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        // Now increment with sr_clr active (should increment r2)
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0000,
            16'h0000,               // inst_src ignored due to sr_clr
            16'h0000, 16'h0000,
            1'b0, 1'b0, 16'h0000, 1'b0, 1'b0,
            1'b1,                   // reg_sr_clr
            1'b1                    // reg_incr
        );
        test_name_str = "REQ_REGISTER_INCREMENT_increment_with_sr_clr";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_STATUS_REGISTER_UPDATE] sr_clear_active
        // =====================================================================
        // First set r2 to non-zero
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0004,               // r2
            16'h0000, 16'h0000,
            16'h00FF,
            1'b1, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        // Now clear r2
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0000, 16'h0000, 16'h0000, 16'h0000,
            1'b0, 1'b0, 16'h0000, 1'b0, 1'b0,
            1'b1,                   // reg_sr_clr
            1'b0
        );
        test_name_str = "REQ_STATUS_REGISTER_UPDATE_sr_clear_active";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_STATUS_REGISTER_UPDATE] sr_write_update
        // =====================================================================
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0004,               // r2
            16'h0000, 16'h0000,
            16'h00AA,               // value to write
            1'b1,                   // reg_dest_wr
            1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_STATUS_REGISTER_UPDATE_sr_write_update";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_STATUS_REGISTER_UPDATE] sr_retain_flags
        // =====================================================================
        // Write to r2 with alu_stat_wr = 0, should retain flags
        apply_cycle(
            4'hF,                   // alu_stat = 1111
            4'h0,                   // alu_stat_wr = 0000 (no update)
            1'b0,
            16'h0004,               // r2
            16'h0000, 16'h0000,
            16'h00F0,               // new upper bits, flags should be retained
            1'b1, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_STATUS_REGISTER_UPDATE_sr_retain_flags";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_STATUS_REGISTER_UPDATE] alu_flag_0_write_0
        // =====================================================================
        apply_cycle(
            4'h0,                   // alu_stat[0] = 0
            4'h1,                   // alu_stat_wr[0] = 1
            1'b0,
            16'h0000, 16'h0000, 16'h0000, 16'h0000,
            1'b0, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_STATUS_REGISTER_UPDATE_alu_flag_0_write_0";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_STATUS_REGISTER_UPDATE] alu_flag_0_write_1
        // =====================================================================
        apply_cycle(
            4'h1,                   // alu_stat[0] = 1
            4'h1,                   // alu_stat_wr[0] = 1
            1'b0,
            16'h0000, 16'h0000, 16'h0000, 16'h0000,
            1'b0, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_STATUS_REGISTER_UPDATE_alu_flag_0_write_1";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_STATUS_REGISTER_UPDATE] alu_flag_1_write_0
        // =====================================================================
        apply_cycle(
            4'h0,                   // alu_stat[1] = 0
            4'h2,                   // alu_stat_wr[1] = 1
            1'b0,
            16'h0000, 16'h0000, 16'h0000, 16'h0000,
            1'b0, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_STATUS_REGISTER_UPDATE_alu_flag_1_write_0";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_STATUS_REGISTER_UPDATE] alu_flag_1_write_1
        // =====================================================================
        apply_cycle(
            4'h2,                   // alu_stat[1] = 1
            4'h2,                   // alu_stat_wr[1] = 1
            1'b0,
            16'h0000, 16'h0000, 16'h0000, 16'h0000,
            1'b0, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_STATUS_REGISTER_UPDATE_alu_flag_1_write_1";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_STATUS_REGISTER_UPDATE] alu_flag_2_write_0
        // =====================================================================
        apply_cycle(
            4'h0,                   // alu_stat[2] = 0
            4'h4,                   // alu_stat_wr[2] = 1
            1'b0,
            16'h0000, 16'h0000, 16'h0000, 16'h0000,
            1'b0, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_STATUS_REGISTER_UPDATE_alu_flag_2_write_0";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_STATUS_REGISTER_UPDATE] alu_flag_2_write_1
        // =====================================================================
        apply_cycle(
            4'h4,                   // alu_stat[2] = 1
            4'h4,                   // alu_stat_wr[2] = 1
            1'b0,
            16'h0000, 16'h0000, 16'h0000, 16'h0000,
            1'b0, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_STATUS_REGISTER_UPDATE_alu_flag_2_write_1";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_STATUS_REGISTER_UPDATE] alu_flag_3_write_0
        // =====================================================================
        apply_cycle(
            4'h0,                   // alu_stat[3] = 0
            4'h8,                   // alu_stat_wr[3] = 1
            1'b0,
            16'h0000, 16'h0000, 16'h0000, 16'h0000,
            1'b0, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_STATUS_REGISTER_UPDATE_alu_flag_3_write_0";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_STATUS_REGISTER_UPDATE] alu_flag_3_write_1
        // =====================================================================
        apply_cycle(
            4'h8,                   // alu_stat[3] = 1
            4'h8,                   // alu_stat_wr[3] = 1
            1'b0,
            16'h0000, 16'h0000, 16'h0000, 16'h0000,
            1'b0, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_STATUS_REGISTER_UPDATE_alu_flag_3_write_1";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_STATUS_REGISTER_UPDATE] alu_priority_over_sr_write
        // =====================================================================
        // alu_stat_wr should override sr write for flags
        apply_cycle(
            4'hF,                   // alu_stat = 1111
            4'hF,                   // alu_stat_wr = 1111 (all flags updated)
            1'b0,
            16'h0004,               // r2
            16'h0000, 16'h0000,
            16'h0000,               // dest_val would set flags to 0
            1'b1,                   // reg_dest_wr
            1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_STATUS_REGISTER_UPDATE_alu_priority_over_sr_write";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_STATUS_OUTPUTS] status_flags_output
        // =====================================================================
        // Set r2 to known value with specific flags
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0004,               // r2
            16'h0000, 16'h0000,
            16'h0105,               // V=1, N=0, Z=1, C=1 (bits 8,2,1,0)
            1'b1, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_STATUS_OUTPUTS_status_flags_output";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_STATUS_OUTPUTS] gie_output_set
        // =====================================================================
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0004,               // r2
            16'h0000, 16'h0000,
            16'h0008,               // GIE = bit 3
            1'b1, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_STATUS_OUTPUTS_gie_output_set";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_STATUS_OUTPUTS] cpuoff_output_set
        // =====================================================================
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0004,               // r2
            16'h0000, 16'h0000,
            16'h0010,               // CPUOFF = bit 4
            1'b1, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_STATUS_OUTPUTS_cpuoff_output_set";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_STATUS_OUTPUTS] oscoff_output_set
        // =====================================================================
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0004,               // r2
            16'h0000, 16'h0000,
            16'h0020,               // OSCOFF = bit 5
            1'b1, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_STATUS_OUTPUTS_oscoff_output_set";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_STATUS_OUTPUTS] scg1_output_set
        // =====================================================================
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0004,               // r2
            16'h0000, 16'h0000,
            16'h0080,               // SCG1 = bit 7
            1'b1, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_STATUS_OUTPUTS_scg1_output_set";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_STATUS_OUTPUTS] gie_output_clear
        // =====================================================================
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0004,               // r2
            16'h0000, 16'h0000,
            16'h0000,               // clear all
            1'b1, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_STATUS_OUTPUTS_gie_output_clear";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_STATUS_OUTPUTS] cpuoff_output_clear
        // =====================================================================
        // Already cleared from previous test
        test_name_str = "REQ_STATUS_OUTPUTS_cpuoff_output_clear";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_STATUS_OUTPUTS] oscoff_output_clear
        // =====================================================================
        test_name_str = "REQ_STATUS_OUTPUTS_oscoff_output_clear";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_STATUS_OUTPUTS] scg1_output_clear
        // =====================================================================
        test_name_str = "REQ_STATUS_OUTPUTS_scg1_output_clear";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_STATUS_OUTPUTS] cpuoff_immediate_write
        // =====================================================================
        // When r2_wr is active, cpuoff should reflect the next value immediately
        // (combinational). We test this by checking cpuoff at the same time.
        // Write to r2 with CPUOFF set
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0004,               // r2
            16'h0000, 16'h0000,
            16'h0010,               // CPUOFF = 1
            1'b1, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_STATUS_OUTPUTS_cpuoff_immediate_write";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_SOURCE_READ] read_r0
        // =====================================================================
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0000,
            16'h0001,               // inst_src = r0
            16'hABCD,               // pc value
            16'h0000,
            1'b0, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_SOURCE_READ_read_r0";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_SOURCE_READ] read_r2
        // =====================================================================
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0000,
            16'h0004,               // inst_src = r2
            16'h0000, 16'h0000,
            1'b0, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_SOURCE_READ_read_r2";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_SOURCE_READ] read_r15
        // =====================================================================
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0000,
            16'h8000,               // inst_src = r15
            16'h0000, 16'h0000,
            1'b0, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_SOURCE_READ_read_r15";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_SOURCE_READ] read_with_sr_clr
        // =====================================================================
        // When sr_clr is active, inst_src_in forces r2 selection
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0000,
            16'h0008,               // inst_src = r3 (should be overridden)
            16'h0000, 16'h0000,
            1'b0, 1'b0, 16'h0000, 1'b0, 1'b0,
            1'b1,                   // reg_sr_clr
            1'b0
        );
        test_name_str = "REQ_SOURCE_READ_read_with_sr_clr";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_SOURCE_READ] read_r1, r3-r14
        // =====================================================================
        for (int i = 1; i <= 14; i = i + 1) begin
            if (i == 2) continue; // r2 already tested
            apply_cycle(
                4'h0, 4'h0, 1'b0,
                16'h0000,
                16'h0001 << i,
                16'h0000, 16'h0000,
                1'b0, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
            );
            test_name_str = $sformatf("REQ_SOURCE_READ_read_r%0d", i);
            check_outputs(test_name_str);
        end

        // =====================================================================
        // [REQ_DESTINATION_READ] read_dest_r0
        // =====================================================================
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0001,               // inst_dest = r0
            16'h0000,
            16'hBEEF,               // pc
            16'h0000,
            1'b0, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_DESTINATION_READ_read_dest_r0";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_DESTINATION_READ] read_dest_r2
        // =====================================================================
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0004,               // inst_dest = r2
            16'h0000, 16'h0000, 16'h0000,
            1'b0, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_DESTINATION_READ_read_dest_r2";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_DESTINATION_READ] read_dest_r15
        // =====================================================================
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h8000,               // inst_dest = r15
            16'h0000, 16'h0000, 16'h0000,
            1'b0, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_DESTINATION_READ_read_dest_r15";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_DESTINATION_READ] read_dest_r1, r3-r14
        // =====================================================================
        for (int i = 1; i <= 14; i = i + 1) begin
            if (i == 2) continue;
            apply_cycle(
                4'h0, 4'h0, 1'b0,
                16'h0001 << i,
                16'h0000, 16'h0000, 16'h0000,
                1'b0, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
            );
            test_name_str = $sformatf("REQ_DESTINATION_READ_read_dest_r%0d", i);
            check_outputs(test_name_str);
        end

        // =====================================================================
        // [REQ_PC_SWITCH] pc_write_active
        // =====================================================================
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0001,               // inst_dest = r0 (PC)
            16'h0000,
            16'h0000,
            16'h1234,               // dest value
            1'b1,                   // reg_dest_wr
            1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_PC_SWITCH_pc_write_active";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_PC_SWITCH] pc_call_active
        // =====================================================================
        apply_cycle(
            4'h0, 4'h0, 1'b0,
            16'h0000,               // inst_dest = none
            16'h0000,
            16'h0000,
            16'h5678,               // dest value
            1'b0,                   // reg_dest_wr = 0
            1'b1,                   // reg_pc_call
            16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_PC_SWITCH_pc_call_active";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_PC_SWITCH] pc_write_byte_mode
        // =====================================================================
        apply_cycle(
            4'h0, 4'h0, 1'b1,       // byte mode
            16'h0001,               // inst_dest = r0 (PC)
            16'h0000,
            16'h0000,
            16'hABCD,               // upper byte should be zeroed
            1'b1,                   // reg_dest_wr
            1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_PC_SWITCH_pc_write_byte_mode";
        check_outputs(test_name_str);

        // =====================================================================
        // [REQ_PC_SWITCH] pc_write_word_mode
        // =====================================================================
        apply_cycle(
            4'h0, 4'h0, 1'b0,       // word mode
            16'h0001,               // inst_dest = r0 (PC)
            16'h0000,
            16'h0000,
            16'hDEAD,
            1'b1, 1'b0, 16'h0000, 1'b0, 1'b0, 1'b0, 1'b0
        );
        test_name_str = "REQ_PC_SWITCH_pc_write_word_mode";
        check_outputs(test_name_str);

        // =====================================================================
        // All tests passed
        // =====================================================================
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
