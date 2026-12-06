module tb_REQ_STATUS_REGISTER_UPDATE;

    // DUT signals
    logic               cpuoff;
    logic               gie;
    logic               oscoff;
    logic [15:0]        pc_sw;
    logic               pc_sw_wr;
    logic [15:0]        reg_dest;
    logic [15:0]        reg_src;
    logic               scg1;
    logic [3:0]         status;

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
        .reg_sp_val     (reg_sp_val),
        .reg_sp_wr      (reg_sp_wr),
        .reg_sr_wr      (reg_sr_wr),
        .reg_sr_clr     (reg_sr_clr),
        .reg_incr       (reg_incr)
    );

    // Expected status register value (r2)
    logic [15:0] expected_r2;

    // Clock generation
    always #5 mclk = ~mclk;

    // Task to apply reset
    task automatic apply_reset();
        puc <= 1'b1;
        @(posedge mclk);
        puc <= 1'b0;
        @(posedge mclk);
    endtask

    // Task to initialize all inputs to inactive/default values
    task automatic init_inputs();
        alu_stat        <= 4'b0;
        alu_stat_wr     <= 4'b0;
        inst_bw         <= 1'b0;
        inst_dest       <= 16'b0;
        inst_src        <= 16'b0;
        pc              <= 16'b0;
        reg_dest_val    <= 16'b0;
        reg_dest_wr     <= 1'b0;
        reg_pc_call     <= 1'b0;
        reg_sp_val      <= 16'b0;
        reg_sp_wr       <= 1'b0;
        reg_sr_wr       <= 1'b0;
        reg_sr_clr      <= 1'b0;
        reg_incr        <= 1'b0;
    endtask

    // Task to apply a clock cycle with given inputs and check status register
    // This task drives inputs, waits for posedge, then checks outputs.
    task automatic cycle_and_check(
        input [3:0]  alu_stat_in,
        input [3:0]  alu_stat_wr_in,
        input        reg_sr_wr_in,
        input        reg_sr_clr_in,
        input [15:0] reg_dest_val_in,
        input [15:0] inst_dest_in,  // to select r2 for write
        input [15:0] expected_r2_val,
        input string fail_msg
    );
        // Drive inputs
        alu_stat     <= alu_stat_in;
        alu_stat_wr  <= alu_stat_wr_in;
        reg_sr_wr    <= reg_sr_wr_in;
        reg_sr_clr   <= reg_sr_clr_in;
        reg_dest_val <= reg_dest_val_in;
        inst_dest    <= inst_dest_in;

        @(posedge mclk);

        // After posedge, check status output and expected_r2
        // status output is r2[3:0] (carry, zero, negative, overflow)
        // We need to read r2 value. The DUT does not output r2 directly,
        // but status[3:0] corresponds to r2[3:0].
        // We can also infer r2[7:3] from cpuoff, gie, oscoff, scg1?
        // cpuoff = r2[4], gie = r2[3], oscoff = r2[5], scg1 = r2[6]
        // So we can reconstruct r2[7:0] from outputs.
        // r2[15:8] are not directly observable, but spec says upper bits [7:3] are updated from dest value when r2_wr asserted.
        // We'll check what we can observe: status[3:0], cpuoff, gie, oscoff, scg1.
        // For full r2 check, we need to rely on expected behavior.
        // We'll check the observable bits.

        // Check status flags
        if (status !== expected_r2_val[3:0]) begin
            $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] %s - status mismatch. Expected %b, got %b", fail_msg, expected_r2_val[3:0], status);
        end

        // Check upper bits [7:3] via control outputs
        if (cpuoff !== expected_r2_val[4]) begin
            $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] %s - cpuoff mismatch. Expected %b, got %b", fail_msg, expected_r2_val[4], cpuoff);
        end
        if (gie !== expected_r2_val[3]) begin
            $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] %s - gie mismatch. Expected %b, got %b", fail_msg, expected_r2_val[3], gie);
        end
        if (oscoff !== expected_r2_val[5]) begin
            $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] %s - oscoff mismatch. Expected %b, got %b", fail_msg, expected_r2_val[5], oscoff);
        end
        if (scg1 !== expected_r2_val[6]) begin
            $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] %s - scg1 mismatch. Expected %b, got %b", fail_msg, expected_r2_val[6], scg1);
        end

        // Update expected_r2 for next cycle
        expected_r2 = expected_r2_val;
    endtask

    // Task to write a known value to r2 via reg_dest_wr and inst_dest=16'h0004 (r2)
    task automatic write_r2(input [15:0] value);
        // Use cycle_and_check with no alu update, no sr_clr, sr_wr=1, dest=r2
        // Expected r2 becomes value
        cycle_and_check(
            .alu_stat_in(4'b0),
            .alu_stat_wr_in(4'b0),
            .reg_sr_wr_in(1'b1),
            .reg_sr_clr_in(1'b0),
            .reg_dest_val_in(value),
            .inst_dest_in(16'h0004), // r2
            .expected_r2_val(value),
            .fail_msg("write_r2")
        );
    endtask

    // Main test sequence
    initial begin
        // Initialize
        mclk = 0;
        init_inputs();
        expected_r2 = 16'b0;

        // Apply reset
        apply_reset();

        // After reset, r2 should be 0
        if (status !== 4'b0 || cpuoff !== 1'b0 || gie !== 1'b0 || oscoff !== 1'b0 || scg1 !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] After reset, r2 not zero");
        end

        // Scenario: sr_clear_active
        // Set r2 to some non-zero value first
        write_r2(16'hFFFF);
        // Now assert reg_sr_clr, expect r2 cleared to 0
        cycle_and_check(
            .alu_stat_in(4'b0),
            .alu_stat_wr_in(4'b0),
            .reg_sr_wr_in(1'b0),
            .reg_sr_clr_in(1'b1),
            .reg_dest_val_in(16'b0),
            .inst_dest_in(16'b0),
            .expected_r2_val(16'b0),
            .fail_msg("sr_clear_active")
        );

        // Scenario: sr_write_update
        // Write a specific pattern to r2 via reg_dest_wr
        write_r2(16'hA5A5);
        // Check that r2 holds the value
        cycle_and_check(
            .alu_stat_in(4'b0),
            .alu_stat_wr_in(4'b0),
            .reg_sr_wr_in(1'b0),
            .reg_sr_clr_in(1'b0),
            .reg_dest_val_in(16'b0),
            .inst_dest_in(16'b0),
            .expected_r2_val(16'hA5A5),
            .fail_msg("sr_write_update hold")
        );

        // Scenario: sr_retain_flags
        // Write a value to r2, then do a cycle with no write, no clear, no alu update.
        // Flags should retain.
        write_r2(16'h5A5A);
        cycle_and_check(
            .alu_stat_in(4'b0),
            .alu_stat_wr_in(4'b0),
            .reg_sr_wr_in(1'b0),
            .reg_sr_clr_in(1'b0),
            .reg_dest_val_in(16'b0),
            .inst_dest_in(16'b0),
            .expected_r2_val(16'h5A5A),
            .fail_msg("sr_retain_flags")
        );

        // Scenarios: alu_flag_X_write_0 and alu_flag_X_write_1
        // For each flag bit (0 to 3), test writing 0 and 1 via alu_stat when alu_stat_wr bit is set.
        // Also test that when alu_stat_wr bit is 0, the flag retains its value.
        // We'll set r2 to a known state, then apply alu updates.

        // Helper: test alu flag update for a specific bit index
        // bit_idx: 0=carry, 1=zero, 2=negative, 3=overflow
        for (int bit_idx = 0; bit_idx < 4; bit_idx++) begin
            // Test writing 0
            // Set r2 to all ones first
            write_r2(16'hFFFF);
            // Now apply alu_stat with 0 at bit_idx, alu_stat_wr with 1 at bit_idx
            // Expected: that flag becomes 0, others remain 1
            logic [3:0] alu_stat_val = 4'b0;
            logic [3:0] alu_stat_wr_val = 4'b0;
            alu_stat_wr_val[bit_idx] = 1'b1;
            // alu_stat_val[bit_idx] is 0
            logic [15:0] exp_r2 = 16'hFFFF;
            exp_r2[bit_idx] = 1'b0;
            cycle_and_check(
                .alu_stat_in(alu_stat_val),
                .alu_stat_wr_in(alu_stat_wr_val),
                .reg_sr_wr_in(1'b0),
                .reg_sr_clr_in(1'b0),
                .reg_dest_val_in(16'b0),
                .inst_dest_in(16'b0),
                .expected_r2_val(exp_r2),
                .fail_msg($sformatf("alu_flag_%0d_write_0", bit_idx))
            );

            // Test writing 1
            // Set r2 to all zeros first
            write_r2(16'h0000);
            alu_stat_val = 4'b0;
            alu_stat_val[bit_idx] = 1'b1;
            alu_stat_wr_val = 4'b0;
            alu_stat_wr_val[bit_idx] = 1'b1;
            exp_r2 = 16'h0000;
            exp_r2[bit_idx] = 1'b1;
            cycle_and_check(
                .alu_stat_in(alu_stat_val),
                .alu_stat_wr_in(alu_stat_wr_val),
                .reg_sr_wr_in(1'b0),
                .reg_sr_clr_in(1'b0),
                .reg_dest_val_in(16'b0),
                .inst_dest_in(16'b0),
                .expected_r2_val(exp_r2),
                .fail_msg($sformatf("alu_flag_%0d_write_1", bit_idx))
            );
        end

        // Scenario: alu_priority_over_sr_write
        // When both alu_stat_wr and reg_sr_wr are active, alu update should take priority for flags.
        // Upper bits [7:3] should still be updated from reg_dest_val when reg_sr_wr is asserted.
        // Set r2 to known value, then apply both alu update and sr write.
        // alu_stat_wr = 4'b1111, alu_stat = 4'b0101 (some pattern)
        // reg_dest_val = 16'hA5A5 (upper bits pattern)
        // Expected: flags = alu_stat, upper bits [7:3] = reg_dest_val[7:3]
        write_r2(16'h0000);
        logic [15:0] exp_priority;
        exp_priority[3:0] = 4'b0101; // alu_stat
        exp_priority[7:4] = 16'hA5A5[7:4]; // from reg_dest_val
        // Note: r2[15:8] are not updated by reg_sr_wr? Spec says upper bits [7:3] are updated from dest value when r2_wr asserted.
        // It doesn't mention bits [15:8]. We'll assume they retain previous value (0).
        exp_priority[15:8] = 8'b0;
        cycle_and_check(
            .alu_stat_in(4'b0101),
            .alu_stat_wr_in(4'b1111),
            .reg_sr_wr_in(1'b1),
            .reg_sr_clr_in(1'b0),
            .reg_dest_val_in(16'hA5A5),
            .inst_dest_in(16'h0004), // r2
            .expected_r2_val(exp_priority),
            .fail_msg("alu_priority_over_sr_write")
        );

        // Additional check: when alu_stat_wr has some bits 0, those flags should come from reg_dest_val if reg_sr_wr is active?
        // Spec: "the status flags are updated from alu_stat when the corresponding alu_stat_wr bits are set,
        // or from the destination value when r2_wr is asserted, or retain their previous values."
        // This implies priority: alu_stat_wr overrides r2_wr for flags. If alu_stat_wr bit is 0, then r2_wr can update that flag.
        // Let's test: alu_stat_wr = 4'b0011 (update only carry and zero), alu_stat = 4'b0000 (write 0 to carry and zero)
        // reg_sr_wr = 1, reg_dest_val = 4'b1111 for flags.
        // Expected: carry=0, zero=0, negative=1, overflow=1 (from reg_dest_val)
        write_r2(16'h0000);
        exp_priority[3:0] = 4'b1100; // negative and overflow from reg_dest_val (1), carry and zero from alu_stat (0)
        exp_priority[7:4] = 16'hA5A5[7:4];
        exp_priority[15:8] = 8'b0;
        cycle_and_check(
            .alu_stat_in(4'b0000),
            .alu_stat_wr_in(4'b0011),
            .reg_sr_wr_in(1'b1),
            .reg_sr_clr_in(1'b0),
            .reg_dest_val_in(16'hA5A5),
            .inst_dest_in(16'h0004),
            .expected_r2_val(exp_priority),
            .fail_msg("alu_priority_partial")
        );

        // Test retain when neither alu_stat_wr nor reg_sr_wr is active for a flag
        write_r2(16'hFFFF);
        cycle_and_check(
            .alu_stat_in(4'b0000),
            .alu_stat_wr_in(4'b0000),
            .reg_sr_wr_in(1'b0),
            .reg_sr_clr_in(1'b0),
            .reg_dest_val_in(16'b0000),
            .inst_dest_in(16'b0000),
            .expected_r2_val(16'hFFFF),
            .fail_msg("retain_all")
        );

        // Test sr_clear overrides everything
        write_r2(16'hFFFF);
        cycle_and_check(
            .alu_stat_in(4'b1111),
            .alu_stat_wr_in(4'b1111),
            .reg_sr_wr_in(1'b1),
            .reg_sr_clr_in(1'b1),
            .reg_dest_val_in(16'hA5A5),
            .inst_dest_in(16'h0004),
            .expected_r2_val(16'b0000),
            .fail_msg("sr_clear_overrides")
        );

        $display("PASS: [REQ_STATUS_REGISTER_UPDATE]");
        $finish;
    end

endmodule
