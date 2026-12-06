`timescale 1ns / 1ps

module tb_REQ_RESET;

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
        .reg_pc_call    (reg_pc_call),
        .reg_sp_val     (reg_sp_val),
        .reg_sp_wr      (reg_sp_wr),
        .reg_sr_wr      (reg_sr_wr),
        .reg_sr_clr     (reg_sr_clr),
        .reg_incr       (reg_incr)
    );

    // Clock generation
    always #5 mclk = ~mclk;

    // Task to apply reset
    task automatic apply_puc;
        puc <= 1'b1;
        @(posedge mclk);
        puc <= 1'b0;
    endtask

    // Task to initialize all inputs to inactive/default state
    task automatic init_inputs;
        alu_stat      <= 4'b0;
        alu_stat_wr   <= 4'b0;
        inst_bw       <= 1'b0;
        inst_dest     <= 16'b0;
        inst_src      <= 16'b0;
        pc            <= 16'h0000;
        reg_dest_val  <= 16'b0;
        reg_dest_wr   <= 1'b0;
        reg_pc_call   <= 1'b0;
        reg_sp_val    <= 16'b0;
        reg_sp_wr     <= 1'b0;
        reg_sr_wr     <= 1'b0;
        reg_sr_clr    <= 1'b0;
        reg_incr      <= 1'b0;
    endtask

    // Task to check that all registers r1..r15 are zero
    // We check by reading each register through reg_src
    task automatic check_all_regs_zero;
        integer i;
        for (i = 1; i <= 15; i++) begin
            inst_src <= (1 << i);
            // Wait for combinational read to settle
            #1;
            if (reg_src !== 16'h0000) begin
                $fatal(1, "FAIL: [REQ_RESET] Register r%0d is not zero after puc. Got 0x%04x", i, reg_src);
            end
        end
    endtask

    // Task to check status register r2 flags and control bits are zero
    task automatic check_status_cleared;
        // Read r2 via reg_src
        inst_src <= 16'h0004; // bit 2 set for r2
        #1;
        if (reg_src !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET] Status register r2 is not zero after puc. Got 0x%04x", reg_src);
        end
        // Also check the dedicated status output
        if (status !== 4'b0000) begin
            $fatal(1, "FAIL: [REQ_RESET] Status flags output not zero after puc. Got 0x%x", status);
        end
        // Check control bit outputs
        if (cpuoff !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] cpuoff not zero after puc.");
        end
        if (gie !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] gie not zero after puc.");
        end
        if (oscoff !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] oscoff not zero after puc.");
        end
        if (scg1 !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] scg1 not zero after puc.");
        end
    endtask

    // Task to write a value to a specific register via dest write
    task automatic write_register;
        input int reg_idx;
        input logic [15:0] value;
        inst_dest <= (1 << reg_idx);
        reg_dest_val <= value;
        reg_dest_wr <= 1'b1;
        @(posedge mclk);
        reg_dest_wr <= 1'b0;
        inst_dest <= 16'b0;
    endtask

    // Task to write to status register via sr write
    task automatic write_sr;
        input logic [15:0] value;
        reg_dest_val <= value;
        reg_sr_wr <= 1'b1;
        inst_dest <= 16'h0004; // r2
        @(posedge mclk);
        reg_sr_wr <= 1'b0;
        inst_dest <= 16'b0;
    endtask

    // ============================================
    // Test: puc_asserted
    // ============================================
    task automatic test_puc_asserted;
        integer i;
        $display("Running test_puc_asserted...");

        // First, write non-zero values to all registers to ensure reset clears them
        // Write to r1..r15 (except r2 which is status, handled separately)
        for (i = 1; i <= 15; i++) begin
            if (i == 2) continue; // skip r2 for now
            write_register(i, 16'hABCD);
        end
        // Write to r2 via sr write
        write_sr(16'hFFFF);

        // Now apply puc
        apply_puc();

        // After puc, all registers should be zero
        check_all_regs_zero();
        check_status_cleared();

        $display("test_puc_asserted PASSED");
    endtask

    // ============================================
    // Test: puc_with_dest_write
    // ============================================
    task automatic test_puc_with_dest_write;
        $display("Running test_puc_with_dest_write...");

        // Apply puc first to get clean state
        apply_puc();

        // Simultaneously assert puc and a dest write
        // puc should override the write
        puc <= 1'b1;
        inst_dest <= 16'h0008; // r3
        reg_dest_val <= 16'h1234;
        reg_dest_wr <= 1'b1;
        @(posedge mclk);
        puc <= 1'b0;
        reg_dest_wr <= 1'b0;
        inst_dest <= 16'b0;

        // Check that r3 is still zero (puc overrides write)
        inst_src <= 16'h0008; // r3
        #1;
        if (reg_src !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET] puc_with_dest_write: r3 not zero after puc with simultaneous write. Got 0x%04x", reg_src);
        end

        // Also verify other registers are zero
        check_all_regs_zero();
        check_status_cleared();

        $display("test_puc_with_dest_write PASSED");
    endtask

    // ============================================
    // Test: puc_with_sr_write
    // ============================================
    task automatic test_puc_with_sr_write;
        $display("Running test_puc_with_sr_write...");

        // Apply puc first
        apply_puc();

        // Simultaneously assert puc and sr write
        puc <= 1'b1;
        inst_dest <= 16'h0004; // r2
        reg_dest_val <= 16'hFFFF;
        reg_sr_wr <= 1'b1;
        @(posedge mclk);
        puc <= 1'b0;
        reg_sr_wr <= 1'b0;
        inst_dest <= 16'b0;

        // Check that r2 is still zero
        check_status_cleared();

        // Also verify other registers are zero
        check_all_regs_zero();

        $display("test_puc_with_sr_write PASSED");
    endtask

    // ============================================
    // Main test sequence
    // ============================================
    initial begin
        // Initialize
        mclk = 1'b0;
        puc = 1'b0;
        init_inputs();

        // Apply initial reset to start from known state
        apply_puc();

        // Run tests
        test_puc_asserted();
        test_puc_with_dest_write();
        test_puc_with_sr_write();

        $display("PASS: [REQ_RESET]");
        $finish;
    end

endmodule
