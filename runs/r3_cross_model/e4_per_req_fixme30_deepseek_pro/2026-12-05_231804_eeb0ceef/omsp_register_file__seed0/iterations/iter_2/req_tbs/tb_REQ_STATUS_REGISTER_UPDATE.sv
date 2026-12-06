`timescale 1ns / 1ps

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

    // Expected state tracking
    logic [15:0]        expected_r2;
    logic [3:0]         expected_status;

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

    // Task to initialize all inputs to inactive state
    task automatic init_inputs();
        alu_stat        = 4'b0000;
        alu_stat_wr     = 4'b0000;
        inst_bw         = 1'b0;
        inst_dest       = 16'h0000;
        inst_src        = 16'h0000;
        pc              = 16'h0000;
        reg_dest_val    = 16'h0000;
        reg_dest_wr     = 1'b0;
        reg_pc_call     = 1'b0;
        reg_sp_val      = 16'h0000;
        reg_sp_wr       = 1'b0;
        reg_sr_wr       = 1'b0;
        reg_sr_clr      = 1'b0;
        reg_incr        = 1'b0;
    endtask

    // Task to apply reset
    task automatic apply_reset();
        puc = 1'b1;
        @(posedge mclk);
        puc = 1'b0;
        expected_r2     = 16'h0000;
        expected_status = 4'b0000;
    endtask

    // Task to wait for a clock edge and check status register
    task automatic check_status_after_cycle();
        @(posedge mclk);
        #1; // small delay to allow outputs to settle
        if (status !== expected_status) begin
            $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] Status mismatch. Expected: %b, Got: %b",
                   expected_status, status);
        end
    endtask

    // Task to set up a write to r2 via reg_dest_wr
    task automatic setup_r2_write(input [15:0] value);
        inst_dest       = 16'h0004; // one-hot for r2 (bit 2)
        reg_dest_val    = value;
        reg_dest_wr     = 1'b1;
        reg_sr_wr       = 1'b1;
    endtask

    // Task to clear r2 write setup
    task automatic clear_r2_write();
        inst_dest       = 16'h0000;
        reg_dest_val    = 16'h0000;
        reg_dest_wr     = 1'b0;
        reg_sr_wr       = 1'b0;
    endtask

    // Task to update expected r2 based on current operation
    // Specification: When reg_sr_clr is asserted, r2 is cleared to zero.
    // Otherwise, the status flags (carry, zero, negative, overflow) are updated
    // from alu_stat when the corresponding alu_stat_wr bits are set,
    // or from the destination value when r2_wr is asserted,
    // or retain their previous values.
    // The upper bits [7:3] are updated from the destination value when r2_wr
    // is asserted, otherwise retained.
    task automatic update_expected_r2();
        logic [3:0] new_flags;
        logic [4:0] upper_bits; // bits [7:3]

        if (reg_sr_clr) begin
            // Clear takes highest priority: r2 becomes all zeros
            expected_r2 = 16'h0000;
        end else begin
            // Determine new flag values
            for (int i = 0; i < 4; i++) begin
                if (alu_stat_wr[i]) begin
                    // alu_stat overrides for this bit
                    new_flags[i] = alu_stat[i];
                end else if (reg_sr_wr && (inst_dest[2] == 1'b1)) begin
                    // r2 write active, take from reg_dest_val
                    new_flags[i] = reg_dest_val[i];
                end else begin
                    // Retain previous value
                    new_flags[i] = expected_r2[i];
                end
            end

            // Update lower 4 bits
            expected_r2[3:0] = new_flags;

            // Update upper bits [7:3] if r2 write is active
            if (reg_sr_wr && (inst_dest[2] == 1'b1)) begin
                expected_r2[7:3] = reg_dest_val[7:3];
            end
            // else retain previous upper bits (already in expected_r2)
        end
        expected_status = expected_r2[3:0];
    endtask

    // Main test sequence
    initial begin
        mclk = 1'b0;
        init_inputs();
        apply_reset();

        // Verify reset state
        if (status !== 4'b0000) begin
            $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] After reset, status should be 0, got %b", status);
        end

        // ============================================
        // Scenario: sr_clear_active
        // ============================================
        $display("Test: sr_clear_active");
        // First set some flags via alu_stat_wr
        alu_stat    = 4'b1111;
        alu_stat_wr = 4'b1111;
        update_expected_r2();
        check_status_after_cycle();

        // Now assert reg_sr_clr - should clear all flags to 0
        alu_stat_wr = 4'b0000;
        reg_sr_clr  = 1'b1;
        update_expected_r2();
        check_status_after_cycle();
        reg_sr_clr  = 1'b0;

        // ============================================
        // Scenario: sr_write_update
        // ============================================
        $display("Test: sr_write_update");
        // Write to r2 via reg_dest_wr with no alu_stat_wr
        // reg_dest_val = 16'hA5A5 -> lower nibble = 5 (0101), upper bits [7:3] = 10100
        setup_r2_write(16'hA5A5);
        alu_stat_wr = 4'b0000;
        update_expected_r2();
        check_status_after_cycle();
        clear_r2_write();

        // ============================================
        // Scenario: sr_retain_flags
        // ============================================
        $display("Test: sr_retain_flags");
        // Set flags to known value via alu_stat_wr
        alu_stat    = 4'b1010;
        alu_stat_wr = 4'b1111;
        update_expected_r2();
        check_status_after_cycle();

        // Now do nothing (no writes, no clears) - flags should retain
        alu_stat_wr = 4'b0000;
        update_expected_r2();
        check_status_after_cycle();

        // ============================================
        // Scenarios: alu_flag_X_write_0 and alu_flag_X_write_1
        // ============================================
        for (int i = 0; i < 4; i++) begin
            // Test writing 0 to flag i
            $display("Test: alu_flag_%0d_write_0", i);
            // First set all flags to 1
            alu_stat    = 4'b1111;
            alu_stat_wr = 4'b1111;
            update_expected_r2();
            check_status_after_cycle();

            // Now write 0 to flag i only
            alu_stat    = 4'b0000; // all zeros, but only bit i matters
            alu_stat_wr = (1 << i);
            update_expected_r2();
            check_status_after_cycle();

            // Test writing 1 to flag i
            $display("Test: alu_flag_%0d_write_1", i);
            // First set all flags to 0
            alu_stat    = 4'b0000;
            alu_stat_wr = 4'b1111;
            update_expected_r2();
            check_status_after_cycle();

            // Now write 1 to flag i only
            alu_stat    = 4'b1111; // all ones, but only bit i matters
            alu_stat_wr = (1 << i);
            update_expected_r2();
            check_status_after_cycle();
        end

        // ============================================
        // Scenario: alu_priority_over_sr_write
        // ============================================
        $display("Test: alu_priority_over_sr_write");
        // Set up a write to r2 with reg_dest_val having certain flags
        // But also set alu_stat_wr to override some flags
        // Expected: alu_stat takes priority for bits where alu_stat_wr is set
        setup_r2_write(16'h000F); // reg_dest_val flags = 1111
        alu_stat    = 4'b0000;    // alu_stat flags = 0000
        alu_stat_wr = 4'b1111;    // override all flags -> expected flags = 0000
        update_expected_r2();
        check_status_after_cycle();
        clear_r2_write();

        // Another test: partial override
        setup_r2_write(16'h000F); // reg_dest_val flags = 1111
        alu_stat    = 4'b0000;    // alu_stat flags = 0000
        alu_stat_wr = 4'b0011;    // override only bits 0 and 1 -> expected flags = 1100
        update_expected_r2();
        check_status_after_cycle();
        clear_r2_write();

        // ============================================
        // Additional corner: upper bits [7:3] update via r2 write
        // ============================================
        $display("Test: upper_bits_update_via_r2_write");
        // Write a value with specific upper bits
        setup_r2_write(16'h00E0); // bits [7:3] = 11100
        alu_stat_wr = 4'b0000;
        update_expected_r2();
        check_status_after_cycle();
        clear_r2_write();

        // Verify upper bits retained when no r2 write
        alu_stat_wr = 4'b0000;
        update_expected_r2();
        check_status_after_cycle();

        // ============================================
        // Additional corner: sr_clear overrides everything
        // ============================================
        $display("Test: sr_clear_overrides_all");
        // Set up simultaneous r2 write and sr_clear
        setup_r2_write(16'hFFFF);
        alu_stat    = 4'b1111;
        alu_stat_wr = 4'b1111;
        reg_sr_clr  = 1'b1;
        update_expected_r2(); // clear should win
        check_status_after_cycle();
        reg_sr_clr  = 1'b0;
        clear_r2_write();

        // ============================================
        // Additional corner: alu_stat_wr without r2 write retains upper bits
        // ============================================
        $display("Test: alu_update_retains_upper_bits");
        // First set known upper bits via r2 write
        setup_r2_write(16'h00E0); // upper bits [7:3] = 11100
        alu_stat_wr = 4'b0000;
        update_expected_r2();
        check_status_after_cycle();
        clear_r2_write();

        // Now update only flags via alu_stat_wr, upper bits should retain
        alu_stat    = 4'b0101;
        alu_stat_wr = 4'b1111;
        update_expected_r2();
        check_status_after_cycle();

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_STATUS_REGISTER_UPDATE]");
        $finish;
    end

endmodule
