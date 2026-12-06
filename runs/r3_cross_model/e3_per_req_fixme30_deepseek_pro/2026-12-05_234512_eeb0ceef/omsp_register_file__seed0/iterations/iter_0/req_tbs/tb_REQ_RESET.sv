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

    // Task to apply reset and check initial state
    task automatic apply_puc_and_check();
        // Apply puc
        puc = 1'b1;
        @(posedge mclk);
        @(negedge mclk);
        puc = 1'b0;
        @(negedge mclk);

        // After reset, check that all registers r1-r15 are zero
        // We check by reading each register through reg_src
        // r0 is special (always pc), not checked for zero
        for (int i = 1; i <= 15; i++) begin
            inst_src = 16'(1 << i);
            inst_dest = 16'h0000;
            reg_dest_wr = 1'b0;
            reg_sp_wr = 1'b0;
            reg_sr_wr = 1'b0;
            reg_sr_clr = 1'b0;
            reg_incr = 1'b0;
            reg_pc_call = 1'b0;
            inst_bw = 1'b0;
            alu_stat = 4'h0;
            alu_stat_wr = 4'h0;
            reg_dest_val = 16'h0000;
            reg_sp_val = 16'h0000;
            pc = 16'h0000;
            @(negedge mclk);
            if (reg_src !== 16'h0000) begin
                $fatal(1, "FAIL: [REQ_RESET] Register r%0d not zero after puc. Expected 16'h0000, got 16'h%04h", i, reg_src);
            end
        end

        // Check status register r2 flags via status output
        if (status !== 4'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] Status flags not zero after puc. Expected 4'h0, got 4'h%01h", status);
        end

        // Check control bits from r2
        if (cpuoff !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] cpuoff not zero after puc. Expected 1'b0, got 1'b%01b", cpuoff);
        end
        if (gie !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] gie not zero after puc. Expected 1'b0, got 1'b%01b", gie);
        end
        if (oscoff !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] oscoff not zero after puc. Expected 1'b0, got 1'b%01b", oscoff);
        end
        if (scg1 !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] scg1 not zero after puc. Expected 1'b0, got 1'b%01b", scg1);
        end
    endtask

    // Task to write a value to a register and verify
    task automatic write_and_check(int reg_idx, logic [15:0] value);
        inst_dest = 16'(1 << reg_idx);
        inst_src = 16'h0000;
        reg_dest_val = value;
        reg_dest_wr = 1'b1;
        reg_sp_wr = 1'b0;
        reg_sr_wr = 1'b0;
        reg_sr_clr = 1'b0;
        reg_incr = 1'b0;
        reg_pc_call = 1'b0;
        inst_bw = 1'b0;
        alu_stat = 4'h0;
        alu_stat_wr = 4'h0;
        reg_sp_val = 16'h0000;
        pc = 16'h0000;
        @(posedge mclk);
        @(negedge mclk);

        // Read back
        inst_dest = 16'h0000;
        inst_src = 16'(1 << reg_idx);
        reg_dest_wr = 1'b0;
        @(negedge mclk);
        if (reg_src !== value) begin
            $fatal(1, "FAIL: [REQ_RESET] Register r%0d write/read mismatch. Expected 16'h%04h, got 16'h%04h", reg_idx, value, reg_src);
        end
    endtask

    // Task to write to status register and verify
    task automatic write_sr_and_check(logic [15:0] value);
        // r2 is status register
        inst_dest = 16'(1 << 2);
        inst_src = 16'h0000;
        reg_dest_val = value;
        reg_dest_wr = 1'b1;
        reg_sp_wr = 1'b0;
        reg_sr_wr = 1'b1;
        reg_sr_clr = 1'b0;
        reg_incr = 1'b0;
        reg_pc_call = 1'b0;
        inst_bw = 1'b0;
        alu_stat = 4'h0;
        alu_stat_wr = 4'h0;
        reg_sp_val = 16'h0000;
        pc = 16'h0000;
        @(posedge mclk);
        @(negedge mclk);

        // Read back
        inst_dest = 16'h0000;
        inst_src = 16'(1 << 2);
        reg_dest_wr = 1'b0;
        reg_sr_wr = 1'b0;
        @(negedge mclk);
        if (reg_src !== value) begin
            $fatal(1, "FAIL: [REQ_RESET] Status register r2 write/read mismatch. Expected 16'h%04h, got 16'h%04h", value, reg_src);
        end
    endtask

    // Initial block for test sequence
    initial begin
        // Initialize all inputs
        mclk = 1'b0;
        puc = 1'b0;
        inst_dest = 16'h0000;
        inst_src = 16'h0000;
        reg_dest_val = 16'h0000;
        reg_dest_wr = 1'b0;
        reg_sp_val = 16'h0000;
        reg_sp_wr = 1'b0;
        reg_sr_wr = 1'b0;
        reg_sr_clr = 1'b0;
        reg_incr = 1'b0;
        reg_pc_call = 1'b0;
        inst_bw = 1'b0;
        alu_stat = 4'h0;
        alu_stat_wr = 4'h0;
        pc = 16'h0000;

        // Wait a few cycles
        repeat(2) @(posedge mclk);

        // ============================================
        // Scenario 1: puc_asserted
        // ============================================
        $display("Running scenario: puc_asserted");
        apply_puc_and_check();

        // ============================================
        // Scenario 2: puc_with_dest_write
        // ============================================
        $display("Running scenario: puc_with_dest_write");

        // First, write some values to registers
        write_and_check(1, 16'hAAAA);
        write_and_check(3, 16'hBBBB);
        write_and_check(5, 16'hCCCC);
        write_and_check(15, 16'hDDDD);

        // Verify they were written
        inst_dest = 16'h0000;
        inst_src = 16'(1 << 1);
        reg_dest_wr = 1'b0;
        @(negedge mclk);
        if (reg_src !== 16'hAAAA) begin
            $fatal(1, "FAIL: [REQ_RESET] Pre-puc write to r1 failed. Expected 16'hAAAA, got 16'h%04h", reg_src);
        end

        // Now apply puc while a dest write is active
        inst_dest = 16'(1 << 4);
        inst_src = 16'h0000;
        reg_dest_val = 16'h1234;
        reg_dest_wr = 1'b1;
        reg_sp_wr = 1'b0;
        reg_sr_wr = 1'b0;
        reg_sr_clr = 1'b0;
        reg_incr = 1'b0;
        reg_pc_call = 1'b0;
        inst_bw = 1'b0;
        alu_stat = 4'h0;
        alu_stat_wr = 4'h0;
        reg_sp_val = 16'h0000;
        pc = 16'h0000;

        // Assert puc
        puc = 1'b1;
        @(posedge mclk);
        @(negedge mclk);
        puc = 1'b0;
        reg_dest_wr = 1'b0;
        @(negedge mclk);

        // Check that all registers are zero after puc, despite the concurrent write
        for (int i = 1; i <= 15; i++) begin
            inst_src = 16'(1 << i);
            inst_dest = 16'h0000;
            @(negedge mclk);
            if (reg_src !== 16'h0000) begin
                $fatal(1, "FAIL: [REQ_RESET] Register r%0d not zero after puc with concurrent dest write. Expected 16'h0000, got 16'h%04h", i, reg_src);
            end
        end

        // Check status flags
        if (status !== 4'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] Status flags not zero after puc with concurrent dest write. Expected 4'h0, got 4'h%01h", status);
        end

        // Check control bits
        if (cpuoff !== 1'b0 || gie !== 1'b0 || oscoff !== 1'b0 || scg1 !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] Control bits not zero after puc with concurrent dest write");
        end

        // ============================================
        // Scenario 3: puc_with_sr_write
        // ============================================
        $display("Running scenario: puc_with_sr_write");

        // First, write some values to registers including status register
        write_and_check(1, 16'hAAAA);
        write_sr_and_check(16'h00F0); // Set some control bits and flags

        // Verify status register was written
        inst_dest = 16'h0000;
        inst_src = 16'(1 << 2);
        reg_dest_wr = 1'b0;
        reg_sr_wr = 1'b0;
        @(negedge mclk);
        if (reg_src !== 16'h00F0) begin
            $fatal(1, "FAIL: [REQ_RESET] Pre-puc write to r2 failed. Expected 16'h00F0, got 16'h%04h", reg_src);
        end

        // Now apply puc while a status register write is active
        inst_dest = 16'(1 << 2);
        inst_src = 16'h0000;
        reg_dest_val = 16'hFFFF;
        reg_dest_wr = 1'b1;
        reg_sp_wr = 1'b0;
        reg_sr_wr = 1'b1;
        reg_sr_clr = 1'b0;
        reg_incr = 1'b0;
        reg_pc_call = 1'b0;
        inst_bw = 1'b0;
        alu_stat = 4'hF;
        alu_stat_wr = 4'hF;
        reg_sp_val = 16'h0000;
        pc = 16'h0000;

        // Assert puc
        puc = 1'b1;
        @(posedge mclk);
        @(negedge mclk);
        puc = 1'b0;
        reg_dest_wr = 1'b0;
        reg_sr_wr = 1'b0;
        @(negedge mclk);

        // Check that all registers are zero after puc, despite the concurrent sr write
        for (int i = 1; i <= 15; i++) begin
            inst_src = 16'(1 << i);
            inst_dest = 16'h0000;
            @(negedge mclk);
            if (reg_src !== 16'h0000) begin
                $fatal(1, "FAIL: [REQ_RESET] Register r%0d not zero after puc with concurrent sr write. Expected 16'h0000, got 16'h%04h", i, reg_src);
            end
        end

        // Check status flags
        if (status !== 4'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] Status flags not zero after puc with concurrent sr write. Expected 4'h0, got 4'h%01h", status);
        end

        // Check control bits
        if (cpuoff !== 1'b0 || gie !== 1'b0 || oscoff !== 1'b0 || scg1 !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] Control bits not zero after puc with concurrent sr write");
        end

        // All checks passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end
endmodule
