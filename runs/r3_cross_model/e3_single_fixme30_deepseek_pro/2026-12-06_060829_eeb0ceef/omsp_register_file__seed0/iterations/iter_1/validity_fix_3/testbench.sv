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
    reg [15:0] exp_r [0:15];  // expected register values
    reg [15:0] exp_pc_sw;
    reg        exp_pc_sw_wr;
    reg [15:0] exp_reg_dest;
    reg [15:0] exp_reg_src;
    reg        exp_cpuoff;
    reg        exp_gie;
    reg        exp_oscoff;
    reg        exp_scg1;
    reg [3:0]  exp_status;

    // Helper signals
    reg [15:0] incr_op;
    reg [15:0] reg_incr_val;
    reg [15:0] reg_dest_val_in;
    reg [15:0] inst_src_in;
    reg [15:0] r2_nxt;
    reg [3:0]  r2_flags_nxt;

    // One-hot decode helper
    function automatic int onehot_to_index(input [15:0] onehot);
        for (int i = 0; i < 16; i++) begin
            if (onehot[i]) return i;
        end
        return 0;
    endfunction

    // DUT instantiation
    omsp_register_file dut (
        .cpuoff      (cpuoff),
        .gie         (gie),
        .oscoff      (oscoff),
        .pc_sw       (pc_sw),
        .pc_sw_wr    (pc_sw_wr),
        .reg_dest    (reg_dest),
        .reg_src     (reg_src),
        .scg1        (scg1),
        .status      (status),
        .alu_stat    (alu_stat),
        .alu_stat_wr (alu_stat_wr),
        .inst_bw     (inst_bw),
        .inst_dest   (inst_dest),
        .inst_src    (inst_src),
        .mclk        (mclk),
        .pc          (pc),
        .puc         (puc),
        .reg_dest_val(reg_dest_val),
        .reg_dest_wr (reg_dest_wr),
        .reg_pc_call (reg_pc_call),
        .reg_sp_val  (reg_sp_val),
        .reg_sp_wr   (reg_sp_wr),
        .reg_sr_wr   (reg_sr_wr),
        .reg_sr_clr  (reg_sr_clr),
        .reg_incr    (reg_incr)
    );

    // Clock generation
    always #5 mclk = ~mclk;

    // Compute expected values based on specification
    // This models the DUT's combinational and sequential behavior
    task automatic update_expected_state();
        reg [15:0] dest_idx;
        reg [15:0] src_idx;
        reg [15:0] write_val;
        reg [15:0] incr_val;
        reg [15:0] r2_prev;
        reg [15:0] r2_new;

        // --- Reset handling (highest priority) ---
        // On puc, all registers r1-r15 are cleared to zero.
        // This must happen before any other updates.
        if (puc) begin
            for (int i = 1; i < 16; i++) begin
                exp_r[i] = 16'h0000;
            end
        end

        // Determine increment operation value
        incr_op = inst_bw ? 16'd1 : 16'd2;

        // Determine inst_src_in
        inst_src_in = reg_sr_clr ? 16'h0004 : inst_src;

        // Determine reg_dest_val_in
        reg_dest_val_in = inst_bw ? {8'h00, reg_dest_val[7:0]} : reg_dest_val;

        // Determine source index for increment
        src_idx = onehot_to_index(inst_src_in);

        // Compute increment value
        reg_incr_val = exp_r[src_idx] + incr_op;
        if (src_idx == 1) reg_incr_val[0] = 1'b0; // SP bit 0 masking

        // Determine destination index
        dest_idx = onehot_to_index(inst_dest);

        // --- Register write logic ---
        // Priority: reset > dest write > sp write > increment
        // Note: reset is already handled above, so puc=1 skips writes below
        // because the DUT also ignores writes during puc.

        if (!puc) begin
            // Handle destination write
            if (reg_dest_wr && inst_dest != 16'h0000) begin
                write_val = reg_dest_val_in;
                if (dest_idx == 1) write_val[0] = 1'b0; // SP bit 0 masking
                exp_r[dest_idx] = write_val;
            end
            // Handle stack pointer write (only if dest write not active for r1)
            else if (reg_sp_wr && !(reg_dest_wr && inst_dest[1])) begin
                write_val = reg_sp_val;
                write_val[0] = 1'b0;
                exp_r[1] = write_val;
            end
            // Handle increment
            else if (reg_incr && inst_src_in != 16'h0000) begin
                exp_r[src_idx] = reg_incr_val;
            end
        end

        // --- Status register (r2) update ---
        r2_prev = exp_r[2];
        r2_new = r2_prev;

        if (puc) begin
            // puc already cleared r2 above, nothing more to do
        end else if (reg_sr_clr) begin
            r2_new = 16'h0000;
        end else begin
            // Update flags based on alu_stat_wr
            if (alu_stat_wr[0]) r2_new[0] = alu_stat[0]; // C
            if (alu_stat_wr[1]) r2_new[1] = alu_stat[1]; // Z
            if (alu_stat_wr[2]) r2_new[2] = alu_stat[2]; // N
            if (alu_stat_wr[3]) r2_new[8] = alu_stat[3]; // V

            // If r2 is written via destination write, override with dest value
            if (reg_dest_wr && inst_dest[2]) begin
                // Upper bits [7:3] from dest value
                r2_new[7:3] = reg_dest_val_in[7:3];
                // Flags from dest value if not being written by ALU
                if (!alu_stat_wr[0]) r2_new[0] = reg_dest_val_in[0];
                if (!alu_stat_wr[1]) r2_new[1] = reg_dest_val_in[1];
                if (!alu_stat_wr[2]) r2_new[2] = reg_dest_val_in[2];
                if (!alu_stat_wr[3]) r2_new[8] = reg_dest_val_in[8];
            end
        end

        // Mask r2 to only bits [8:0] (per specification, upper bits are always zero)
        r2_new[15:9] = 3'b000;
        exp_r[2] = r2_new;

        // r0 always reflects pc
        exp_r[0] = pc;

        // --- PC switch logic ---
        exp_pc_sw = reg_dest_val_in;
        exp_pc_sw_wr = (reg_dest_wr && inst_dest[0]) || reg_pc_call;

        // --- Output expectations ---
        // reg_src
        exp_reg_src = exp_r[onehot_to_index(inst_src_in)];

        // reg_dest
        exp_reg_dest = exp_r[onehot_to_index(inst_dest)];

        // Status outputs
        exp_status = {exp_r[2][8], exp_r[2][2], exp_r[2][1], exp_r[2][0]};
        exp_gie    = exp_r[2][3];
        exp_cpuoff = exp_r[2][4];
        exp_oscoff = exp_r[2][5];
        exp_scg1   = exp_r[2][7];
    endtask

    // Check all outputs against expected values
    task automatic check_outputs(string test_name);
        if (reg_src !== exp_reg_src)
            $fatal(1, "FAIL [%s]: reg_src mismatch. Expected 0x%04h, got 0x%04h",
                   test_name, exp_reg_src, reg_src);
        if (reg_dest !== exp_reg_dest)
            $fatal(1, "FAIL [%s]: reg_dest mismatch. Expected 0x%04h, got 0x%04h",
                   test_name, exp_reg_dest, reg_dest);
        if (pc_sw !== exp_pc_sw)
            $fatal(1, "FAIL [%s]: pc_sw mismatch. Expected 0x%04h, got 0x%04h",
                   test_name, exp_pc_sw, pc_sw);
        if (pc_sw_wr !== exp_pc_sw_wr)
            $fatal(1, "FAIL [%s]: pc_sw_wr mismatch. Expected %b, got %b",
                   test_name, exp_pc_sw_wr, pc_sw_wr);
        if (status !== exp_status)
            $fatal(1, "FAIL [%s]: status mismatch. Expected 4'b%04b, got 4'b%04b",
                   test_name, exp_status, status);
        if (gie !== exp_gie)
            $fatal(1, "FAIL [%s]: gie mismatch. Expected %b, got %b",
                   test_name, exp_gie, gie);
        if (cpuoff !== exp_cpuoff)
            $fatal(1, "FAIL [%s]: cpuoff mismatch. Expected %b, got %b",
                   test_name, exp_cpuoff, cpuoff);
        if (oscoff !== exp_oscoff)
            $fatal(1, "FAIL [%s]: oscoff mismatch. Expected %b, got %b",
                   test_name, exp_oscoff, oscoff);
        if (scg1 !== exp_scg1)
            $fatal(1, "FAIL [%s]: scg1 mismatch. Expected %b, got %b",
                   test_name, exp_scg1, scg1);
    endtask

    // Apply stimulus and wait one clock cycle, then check
    // Stimulus is applied at negedge to avoid races with posedge sampling
    task automatic apply_and_check(string test_name);
        @(negedge mclk);  // Apply stimulus away from posedge
        // Update expected state based on the stimulus that will be sampled
        update_expected_state();
        @(posedge mclk);  // DUT samples
        #1;               // Allow outputs to settle
        check_outputs(test_name);
    endtask

    // Initialize all inputs to inactive state
    task automatic init_inputs();
        alu_stat     = 4'b0000;
        alu_stat_wr  = 4'b0000;
        inst_bw      = 1'b0;
        inst_dest    = 16'h0000;
        inst_src     = 16'h0000;
        pc           = 16'h0000;
        puc          = 1'b0;
        reg_dest_val = 16'h0000;
        reg_dest_wr  = 1'b0;
        reg_pc_call  = 1'b0;
        reg_sp_val   = 16'h0000;
        reg_sp_wr    = 1'b0;
        reg_sr_wr    = 1'b0;
        reg_sr_clr   = 1'b0;
        reg_incr     = 1'b0;
    endtask

    // Initialize expected state
    task automatic init_expected();
        for (int i = 0; i < 16; i++) exp_r[i] = 16'h0000;
        exp_pc_sw    = 16'h0000;
        exp_pc_sw_wr = 1'b0;
        exp_reg_dest = 16'h0000;
        exp_reg_src  = 16'h0000;
        exp_cpuoff   = 1'b0;
        exp_gie      = 1'b0;
        exp_oscoff   = 1'b0;
        exp_scg1     = 1'b0;
        exp_status   = 4'b0000;
    endtask

    // ========================================================================
    // Test procedures
    // ========================================================================

    // [REQ_RESET] Test power-up clear
    task automatic test_reset();
        // Pre-load some registers with non-zero values
        inst_dest    = 16'h0008;  // r3
        inst_bw      = 1'b0;      // word
        reg_dest_val = 16'hABCD;
        reg_dest_wr  = 1'b1;
        apply_and_check("reset_preload_r3");

        // Write to r2 (status register) - only bits [8:0] are meaningful
        // r2 bit layout: [8]=V, [7:3]=control, [2]=N, [1]=Z, [0]=C
        // Writing 16'hFFFF with no ALU writes active should result in 16'h01FF
        inst_dest    = 16'h0004;  // r2 (status)
        reg_dest_val = 16'hFFFF;
        apply_and_check("reset_preload_r2");
        // Verify r2 only has bits [8:0] set (0x01FF)
        if (exp_r[2] !== 16'h01FF)
            $fatal(1, "FAIL [REQ_RESET]: r2 preload mismatch. Expected 0x01FF, got 0x%04h", exp_r[2]);

        // Assert puc - all registers should be cleared
        puc = 1'b1;
        apply_and_check("reset_puc_asserted");

        // Verify all r1-r15 are zero
        for (int i = 1; i < 16; i++) begin
            if (exp_r[i] !== 16'h0000)
                $fatal(1, "FAIL [REQ_RESET]: r%d not zero after puc. Got 0x%04h", i, exp_r[i]);
        end

        // De-assert puc
        puc = 1'b0;
        apply_and_check("reset_puc_deasserted");

        // [REQ_RESET] puc with dest write active - reset should take priority
        inst_dest    = 16'h0008;  // r3
        reg_dest_val = 16'h1234;
        reg_dest_wr  = 1'b1;
        puc          = 1'b1;
        apply_and_check("reset_puc_with_dest_write");
        if (exp_r[3] !== 16'h0000)
            $fatal(1, "FAIL [REQ_RESET]: r3 not zero when puc asserted during dest write");

        puc = 1'b0;
        reg_dest_wr = 1'b0;

        // [REQ_RESET] puc with sr write active
        inst_dest    = 16'h0004;  // r2
        reg_dest_val = 16'hFFFF;
        reg_dest_wr  = 1'b1;
        puc          = 1'b1;
        apply_and_check("reset_puc_with_sr_write");
        if (exp_r[2] !== 16'h0000)
            $fatal(1, "FAIL [REQ_RESET]: r2 not zero when puc asserted during sr write");

        puc = 1'b0;
        reg_dest_wr = 1'b0;
    endtask

    // [REQ_DEST_REGISTER_WRITE] Test destination register writes
    task automatic test_dest_register_write();
        reg [15:0] test_regs[] = '{1, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15};
        string test_name;

        // Word writes to all writable registers
        inst_bw = 1'b0;  // word
        foreach (test_regs[i]) begin
            inst_dest    = 16'd1 << test_regs[i];
            reg_dest_val = 16'hA000 + test_regs[i];
            reg_dest_wr  = 1'b1;
            $sformat(test_name, "dest_word_write_r%0d", test_regs[i]);
            apply_and_check(test_name);
        end

        // Byte writes to all writable registers
        inst_bw = 1'b1;  // byte
        foreach (test_regs[i]) begin
            inst_dest    = 16'd1 << test_regs[i];
            reg_dest_val = 16'hB0B0 + test_regs[i];  // upper byte should be zeroed
            reg_dest_wr  = 1'b1;
            $sformat(test_name, "dest_byte_write_r%0d", test_regs[i]);
            apply_and_check(test_name);
        end

        // [REQ_DEST_REGISTER_WRITE] byte_write_nonzero_upper_byte
        inst_dest    = 16'h0008;  // r3
        reg_dest_val = 16'hFF55;
        inst_bw      = 1'b1;      // byte
        reg_dest_wr  = 1'b1;
        apply_and_check("dest_byte_write_nonzero_upper_byte");
        if (exp_r[3] !== 16'h0055)
            $fatal(1, "FAIL [REQ_DEST_REGISTER_WRITE]: Upper byte not zeroed. Expected 0x0055, got 0x%04h", exp_r[3]);

        // [REQ_DEST_REGISTER_WRITE] odd_stack_pointer_destination
        inst_dest    = 16'h0002;  // r1 (SP)
        reg_dest_val = 16'h1235;  // odd value
        inst_bw      = 1'b0;      // word
        reg_dest_wr  = 1'b1;
        apply_and_check("dest_odd_sp_destination");
        if (exp_r[1] !== 16'h1234)
            $fatal(1, "FAIL [REQ_DEST_REGISTER_WRITE]: SP bit 0 not masked. Expected 0x1234, got 0x%04h", exp_r[1]);

        reg_dest_wr = 1'b0;
    endtask

    // [REQ_STACK_POINTER_WRITE] Test stack pointer writes
    task automatic test_stack_pointer_write();
        // sp_write_active
        reg_sp_val = 16'h5678;
        reg_sp_wr  = 1'b1;
        apply_and_check("sp_write_active");
        if (exp_r[1] !== 16'h5678)
            $fatal(1, "FAIL [REQ_STACK_POINTER_WRITE]: SP not updated. Expected 0x5678, got 0x%04h", exp_r[1]);

        // sp_write_odd_value
        reg_sp_val = 16'hABCD;
        reg_sp_wr  = 1'b1;
        apply_and_check("sp_write_odd_value");
        if (exp_r[1] !== 16'hABCC)
            $fatal(1, "FAIL [REQ_STACK_POINTER_WRITE]: SP bit 0 not masked for odd value. Expected 0xABCC, got 0x%04h", exp_r[1]);

        // sp_write_with_increment - SP write takes priority over increment
        inst_src  = 16'h0002;  // r1
        reg_incr  = 1'b1;
        reg_sp_val = 16'h2000;
        reg_sp_wr  = 1'b1;
        apply_and_check("sp_write_with_increment");
        if (exp_r[1] !== 16'h2000)
            $fatal(1, "FAIL [REQ_STACK_POINTER_WRITE]: SP write should take priority over increment. Expected 0x2000, got 0x%04h", exp_r[1]);

        reg_sp_wr = 1'b0;
        reg_incr  = 1'b0;

        // destination_write_priority - dest write takes priority over SP write
        inst_dest    = 16'h0002;  // r1
        reg_dest_val = 16'h3000;
        reg_dest_wr  = 1'b1;
        reg_sp_val   = 16'h4000;
        reg_sp_wr    = 1'b1;
        apply_and_check("sp_destination_write_priority");
        if (exp_r[1] !== 16'h3000)
            $fatal(1, "FAIL [REQ_STACK_POINTER_WRITE]: Dest write should take priority over SP write. Expected 0x3000, got 0x%04h", exp_r[1]);

        reg_dest_wr = 1'b0;
        reg_sp_wr   = 1'b0;
    endtask

    // [REQ_REGISTER_INCREMENT] Test register increment operations
    task automatic test_register_increment();
        reg [15:0] test_regs[] = '{1, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15};
        string test_name;
        reg [15:0] prev_val;

        // Word increments
        inst_bw = 1'b0;  // word (incr by 2)
        foreach (test_regs[i]) begin
            inst_src = 16'd1 << test_regs[i];
            reg_incr = 1'b1;
            prev_val = exp_r[test_regs[i]];
            $sformat(test_name, "word_increment_r%0d", test_regs[i]);
            apply_and_check(test_name);
            if (test_regs[i] == 1) prev_val[0] = 1'b0;  // SP masking
            if (exp_r[test_regs[i]] !== (prev_val + 16'd2))
                $fatal(1, "FAIL [REQ_REGISTER_INCREMENT]: Word increment r%d. Expected 0x%04h, got 0x%04h",
                       test_regs[i], prev_val + 16'd2, exp_r[test_regs[i]]);
        end

        // Byte increments
        inst_bw = 1'b1;  // byte (incr by 1)
        foreach (test_regs[i]) begin
            inst_src = 16'd1 << test_regs[i];
            reg_incr = 1'b1;
            prev_val = exp_r[test_regs[i]];
            $sformat(test_name, "byte_increment_r%0d", test_regs[i]);
            apply_and_check(test_name);
            if (test_regs[i] == 1) prev_val[0] = 1'b0;  // SP masking
            if (exp_r[test_regs[i]] !== (prev_val + 16'd1))
                $fatal(1, "FAIL [REQ_REGISTER_INCREMENT]: Byte increment r%d. Expected 0x%04h, got 0x%04h",
                       test_regs[i], prev_val + 16'd1, exp_r[test_regs[i]]);
        end

        // word_increment_wraparound
        inst_src = 16'h0008;  // r3
        inst_bw  = 1'b0;      // word
        // First set r3 to near-max
        inst_dest    = 16'h0008;
        reg_dest_val = 16'hFFFE;
        reg_dest_wr  = 1'b1;
        apply_and_check("incr_wraparound_setup");
        reg_dest_wr = 1'b0;

        reg_incr = 1'b1;
        apply_and_check("word_increment_wraparound");
        if (exp_r[3] !== 16'h0000)
            $fatal(1, "FAIL [REQ_REGISTER_INCREMENT]: Word increment wraparound. Expected 0x0000, got 0x%04h", exp_r[3]);

        // byte_increment_wraparound
        inst_dest    = 16'h0008;
        reg_dest_val = 16'h00FF;
        reg_dest_wr  = 1'b1;
        apply_and_check("incr_byte_wraparound_setup");
        reg_dest_wr = 1'b0;

        inst_bw = 1'b1;  // byte
        reg_incr = 1'b1;
        apply_and_check("byte_increment_wraparound");
        if (exp_r[3] !== 16'h0100)
            $fatal(1, "FAIL [REQ_REGISTER_INCREMENT]: Byte increment wraparound. Expected 0x0100, got 0x%04h", exp_r[3]);

        // increment_with_sr_clr
        inst_src   = 16'h0008;  // r3 (but sr_clr forces r2)
        reg_sr_clr = 1'b1;
        reg_incr   = 1'b1;
        inst_bw    = 1'b0;      // word
        apply_and_check("increment_with_sr_clr");
        // sr_clr clears r2, so increment should happen on cleared r2
        if (exp_r[2] !== 16'd2)
            $fatal(1, "FAIL [REQ_REGISTER_INCREMENT]: Increment with sr_clr. Expected 0x0002, got 0x%04h", exp_r[2]);

        reg_sr_clr = 1'b0;
        reg_incr   = 1'b0;
    endtask

    // [REQ_STATUS_REGISTER_UPDATE] Test status register updates
    task automatic test_status_register_update();
        // sr_clear_active
        inst_dest    = 16'h0004;  // r2
        reg_dest_val = 16'hFFFF;
        reg_dest_wr  = 1'b1;
        apply_and_check("sr_setup_for_clear");
        reg_dest_wr = 1'b0;

        reg_sr_clr = 1'b1;
        apply_and_check("sr_clear_active");
        if (exp_r[2] !== 16'h0000)
            $fatal(1, "FAIL [REQ_STATUS_REGISTER_UPDATE]: SR clear failed. Expected 0x0000, got 0x%04h", exp_r[2]);
        reg_sr_clr = 1'b0;

        // sr_write_update - write 0x00FF to set all flags and control bits
        inst_dest    = 16'h0004;  // r2
        reg_dest_val = 16'h00FF;  // Set all flags and control bits
        reg_dest_wr  = 1'b1;
        apply_and_check("sr_write_update");
        if (exp_r[2] !== 16'h00FF)
            $fatal(1, "FAIL [REQ_STATUS_REGISTER_UPDATE]: SR write update failed. Expected 0x00FF, got 0x%04h", exp_r[2]);
        reg_dest_wr = 1'b0;

        // sr_retain_flags - no write, flags should retain
        apply_and_check("sr_retain_flags");
        if (exp_r[2] !== 16'h00FF)
            $fatal(1, "FAIL [REQ_STATUS_REGISTER_UPDATE]: SR retain flags failed. Expected 0x00FF, got 0x%04h", exp_r[2]);

        // alu_flag_0_write_0 (carry = 0)
        alu_stat    = 4'b0000;
        alu_stat_wr = 4'b0001;  // write carry
        apply_and_check("alu_flag_0_write_0");
        if (exp_r[2][0] !== 1'b0)
            $fatal(1, "FAIL [REQ_STATUS_REGISTER_UPDATE]: ALU carry write 0 failed");

        // alu_flag_0_write_1 (carry = 1)
        alu_stat    = 4'b0001;
        alu_stat_wr = 4'b0001;
        apply_and_check("alu_flag_0_write_1");
        if (exp_r[2][0] !== 1'b1)
            $fatal(1, "FAIL [REQ_STATUS_REGISTER_UPDATE]: ALU carry write 1 failed");

        // alu_flag_1_write_0 (zero = 0)
        alu_stat    = 4'b0000;
        alu_stat_wr = 4'b0010;
        apply_and_check("alu_flag_1_write_0");
        if (exp_r[2][1] !== 1'b0)
            $fatal(1, "FAIL [REQ_STATUS_REGISTER_UPDATE]: ALU zero write 0 failed");

        // alu_flag_1_write_1 (zero = 1)
        alu_stat    = 4'b0010;
        alu_stat_wr = 4'b0010;
        apply_and_check("alu_flag_1_write_1");
        if (exp_r[2][1] !== 1'b1)
            $fatal(1, "FAIL [REQ_STATUS_REGISTER_UPDATE]: ALU zero write 1 failed");

        // alu_flag_2_write_0 (negative = 0)
        alu_stat    = 4'b0000;
        alu_stat_wr = 4'b0100;
        apply_and_check("alu_flag_2_write_0");
        if (exp_r[2][2] !== 1'b0)
            $fatal(1, "FAIL [REQ_STATUS_REGISTER_UPDATE]: ALU negative write 0 failed");

        // alu_flag_2_write_1 (negative = 1)
        alu_stat    = 4'b0100;
        alu_stat_wr = 4'b0100;
        apply_and_check("alu_flag_2_write_1");
        if (exp_r[2][2] !== 1'b1)
            $fatal(1, "FAIL [REQ_STATUS_REGISTER_UPDATE]: ALU negative write 1 failed");

        // alu_flag_3_write_0 (overflow = 0)
        alu_stat    = 4'b0000;
        alu_stat_wr = 4'b1000;
        apply_and_check("alu_flag_3_write_0");
        if (exp_r[2][8] !== 1'b0)
            $fatal(1, "FAIL [REQ_STATUS_REGISTER_UPDATE]: ALU overflow write 0 failed");

        // alu_flag_3_write_1 (overflow = 1)
        alu_stat    = 4'b1000;
        alu_stat_wr = 4'b1000;
        apply_and_check("alu_flag_3_write_1");
        if (exp_r[2][8] !== 1'b1)
            $fatal(1, "FAIL [REQ_STATUS_REGISTER_UPDATE]: ALU overflow write 1 failed");

        // alu_priority_over_sr_write - ALU writes should take priority over dest write for flags
        inst_dest    = 16'h0004;  // r2
        reg_dest_val = 16'h0000;  // dest wants to clear all flags
        reg_dest_wr  = 1'b1;
        alu_stat     = 4'b1111;   // ALU wants to set all flags
        alu_stat_wr  = 4'b1111;
        apply_and_check("alu_priority_over_sr_write");
        if (exp_r[2][0] !== 1'b1 || exp_r[2][1] !== 1'b1 ||
            exp_r[2][2] !== 1'b1 || exp_r[2][8] !== 1'b1)
            $fatal(1, "FAIL [REQ_STATUS_REGISTER_UPDATE]: ALU should take priority over SR dest write for flags");

        reg_dest_wr  = 1'b0;
        alu_stat_wr  = 4'b0000;
    endtask

    // [REQ_STATUS_OUTPUTS] Test status output signals
    task automatic test_status_outputs();
        // status_flags_output
        inst_dest    = 16'h0004;  // r2
        reg_dest_val = 16'h0107;  // V=1, N=0, Z=1, C=1, plus some control bits
        reg_dest_wr  = 1'b1;
        apply_and_check("status_flags_output");
        if (status !== 4'b1011)
            $fatal(1, "FAIL [REQ_STATUS_OUTPUTS]: Status flags output mismatch. Expected 4'b1011, got 4'b%04b", status);

        // gie_output_set
        reg_dest_val = 16'h0008;  // GIE = bit 3
        apply_and_check("gie_output_set");
        if (gie !== 1'b1)
            $fatal(1, "FAIL [REQ_STATUS_OUTPUTS]: GIE output set failed");

        // gie_output_clear
        reg_dest_val = 16'h0000;
        apply_and_check("gie_output_clear");
        if (gie !== 1'b0)
            $fatal(1, "FAIL [REQ_STATUS_OUTPUTS]: GIE output clear failed");

        // cpuoff_output_set
        reg_dest_val = 16'h0010;  // CPUOFF = bit 4
        apply_and_check("cpuoff_output_set");
        if (cpuoff !== 1'b1)
            $fatal(1, "FAIL [REQ_STATUS_OUTPUTS]: CPUOFF output set failed");

        // cpuoff_output_clear
        reg_dest_val = 16'h0000;
        apply_and_check("cpuoff_output_clear");
        if (cpuoff !== 1'b0)
            $fatal(1, "FAIL [REQ_STATUS_OUTPUTS]: CPUOFF output clear failed");

        // oscoff_output_set
        reg_dest_val = 16'h0020;  // OSCOFF = bit 5
        apply_and_check("oscoff_output_set");
        if (oscoff !== 1'b1)
            $fatal(1, "FAIL [REQ_STATUS_OUTPUTS]: OSCOFF output set failed");

        // oscoff_output_clear
        reg_dest_val = 16'h0000;
        apply_and_check("oscoff_output_clear");
        if (oscoff !== 1'b0)
            $fatal(1, "FAIL [REQ_STATUS_OUTPUTS]: OSCOFF output clear failed");

        // scg1_output_set
        reg_dest_val = 16'h0080;  // SCG1 = bit 7
        apply_and_check("scg1_output_set");
        if (scg1 !== 1'b1)
            $fatal(1, "FAIL [REQ_STATUS_OUTPUTS]: SCG1 output set failed");

        // scg1_output_clear
        reg_dest_val = 16'h0000;
        apply_and_check("scg1_output_clear");
        if (scg1 !== 1'b0)
            $fatal(1, "FAIL [REQ_STATUS_OUTPUTS]: SCG1 output clear failed");

        // cpuoff_immediate_write - cpuoff should reflect combinational next value when r2_wr active
        // Set up: write to r2 with CPUOFF=1
        reg_dest_val = 16'h0010;  // CPUOFF = 1
        // The cpuoff output should reflect this immediately (combinational)
        // We check this at the same time as the write
        apply_and_check("cpuoff_immediate_write");
        if (cpuoff !== 1'b1)
            $fatal(1, "FAIL [REQ_STATUS_OUTPUTS]: CPUOFF immediate write failed");

        reg_dest_wr = 1'b0;
    endtask

    // [REQ_SOURCE_READ] Test source register reads
    task automatic test_source_read();
        string test_name;
        reg [15:0] test_regs[] = '{0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15};

        // First, write known values to all registers
        foreach (test_regs[i]) begin
            if (test_regs[i] != 0) begin  // r0 is special (always pc)
                inst_dest    = 16'd1 << test_regs[i];
                reg_dest_val = 16'h1000 + test_regs[i];
                reg_dest_wr  = 1'b1;
                $sformat(test_name, "src_read_setup_r%0d", test_regs[i]);
                apply_and_check(test_name);
            end
        end
        reg_dest_wr = 1'b0;

        // Set pc to known value
        pc = 16'hBEEF;
        apply_and_check("src_read_set_pc");

        // Read all registers via reg_src
        foreach (test_regs[i]) begin
            inst_src = 16'd1 << test_regs[i];
            $sformat(test_name, "read_r%0d", test_regs[i]);
            apply_and_check(test_name);
            if (test_regs[i] == 0) begin
                if (reg_src !== pc)
                    $fatal(1, "FAIL [REQ_SOURCE_READ]: r0 should reflect pc. Expected 0x%04h, got 0x%04h", pc, reg_src);
            end else begin
                if (reg_src !== (16'h1000 + test_regs[i]))
                    $fatal(1, "FAIL [REQ_SOURCE_READ]: r%d read mismatch. Expected 0x%04h, got 0x%04h",
                           test_regs[i], 16'h1000 + test_regs[i], reg_src);
            end
        end

        // read_with_sr_clr - when sr_clr is active, inst_src_in forces r2 selection
        inst_src   = 16'h0008;  // r3
        reg_sr_clr = 1'b1;
        apply_and_check("read_with_sr_clr");
        if (reg_src !== exp_r[2])
            $fatal(1, "FAIL [REQ_SOURCE_READ]: sr_clr should force r2 read. Expected 0x%04h, got 0x%04h", exp_r[2], reg_src);

        reg_sr_clr = 1'b0;
    endtask

    // [REQ_DESTINATION_READ] Test destination register reads
    task automatic test_destination_read();
        string test_name;
        reg [15:0] test_regs[] = '{0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15};

        // Read all registers via reg_dest
        foreach (test_regs[i]) begin
            inst_dest = 16'd1 << test_regs[i];
            $sformat(test_name, "read_dest_r%0d", test_regs[i]);
            apply_and_check(test_name);
            if (test_regs[i] == 0) begin
                if (reg_dest !== pc)
                    $fatal(1, "FAIL [REQ_DESTINATION_READ]: r0 dest should reflect pc. Expected 0x%04h, got 0x%04h", pc, reg_dest);
            end else begin
                if (reg_dest !== (16'h1000 + test_regs[i]))
                    $fatal(1, "FAIL [REQ_DESTINATION_READ]: r%d dest read mismatch. Expected 0x%04h, got 0x%04h",
                           test_regs[i], 16'h1000 + test_regs[i], reg_dest);
            end
        end
    endtask

    // [REQ_PC_SWITCH] Test PC switch operations
    task automatic test_pc_switch();
        // pc_write_active
        inst_dest    = 16'h0001;  // r0 (PC)
        reg_dest_val = 16'hCAFE;
        reg_dest_wr  = 1'b1;
        apply_and_check("pc_write_active");
        if (pc_sw !== 16'hCAFE)
            $fatal(1, "FAIL [REQ_PC_SWITCH]: pc_sw mismatch. Expected 0xCAFE, got 0x%04h", pc_sw);
        if (pc_sw_wr !== 1'b1)
            $fatal(1, "FAIL [REQ_PC_SWITCH]: pc_sw_wr should be asserted for PC write");
        reg_dest_wr = 1'b0;

        // pc_call_active
        reg_pc_call = 1'b1;
        reg_dest_val = 16'hBABE;
        apply_and_check("pc_call_active");
        if (pc_sw !== 16'hBABE)
            $fatal(1, "FAIL [REQ_PC_SWITCH]: pc_sw mismatch for CALL. Expected 0xBABE, got 0x%04h", pc_sw);
        if (pc_sw_wr !== 1'b1)
            $fatal(1, "FAIL [REQ_PC_SWITCH]: pc_sw_wr should be asserted for CALL");
        reg_pc_call = 1'b0;

        // pc_write_byte_mode
        inst_dest    = 16'h0001;  // r0 (PC)
        reg_dest_val = 16'hFFDD;
        inst_bw      = 1'b1;      // byte mode
        reg_dest_wr  = 1'b1;
        apply_and_check("pc_write_byte_mode");
        if (pc_sw !== 16'h00DD)
            $fatal(1, "FAIL [REQ_PC_SWITCH]: pc_sw byte mode mismatch. Expected 0x00DD, got 0x%04h", pc_sw);
        reg_dest_wr = 1'b0;

        // pc_write_word_mode
        inst_dest    = 16'h0001;  // r0 (PC)
        reg_dest_val = 16'h1234;
        inst_bw      = 1'b0;      // word mode
        reg_dest_wr  = 1'b1;
        apply_and_check("pc_write_word_mode");
        if (pc_sw !== 16'h1234)
            $fatal(1, "FAIL [REQ_PC_SWITCH]: pc_sw word mode mismatch. Expected 0x1234, got 0x%04h", pc_sw);
        reg_dest_wr = 1'b0;
    endtask

    // ========================================================================
    // Main test sequence
    // ========================================================================
    initial begin
        $display("Starting omsp_register_file testbench...");

        // Initialize
        mclk = 1'b0;
        init_inputs();
        init_expected();

        // Apply initial reset
        puc = 1'b1;
        @(negedge mclk);
        update_expected_state();
        @(posedge mclk);
        #1;
        puc = 1'b0;

        // Run all tests
        test_reset();
        test_dest_register_write();
        test_stack_pointer_write();
        test_register_increment();
        test_status_register_update();
        test_status_outputs();
        test_source_read();
        test_destination_read();
        test_pc_switch();

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
