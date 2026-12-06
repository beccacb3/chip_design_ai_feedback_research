module tb_REQ_STATUS_OUTPUTS;

    // DUT interface signals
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
        .inst_src      (inst_src),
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

    // Expected state tracking
    logic [15:0] expected_r2;
    logic [3:0]  expected_status;
    logic        expected_gie;
    logic        expected_cpuoff;
    logic        expected_oscoff;
    logic        expected_scg1;

    // Helper to update expected state after a write to r2
    task automatic update_expected_r2(input [15:0] new_val);
        expected_r2 = new_val;
        expected_status = expected_r2[8:5];  // V,N,Z,C are bits 8,2,1,0? Wait, spec says bits 8,2,1,0 for V,N,Z,C.
        // Let's re-read: "status output (bits 8, 2, 1, 0 for V, N, Z, C)"
        // So status[3] = r2[8] (V), status[2] = r2[2] (N), status[1] = r2[1] (Z), status[0] = r2[0] (C)
        expected_status[3] = expected_r2[8];
        expected_status[2] = expected_r2[2];
        expected_status[1] = expected_r2[1];
        expected_status[0] = expected_r2[0];
        expected_gie     = expected_r2[3];
        expected_cpuoff  = expected_r2[4];
        expected_oscoff  = expected_r2[5];
        expected_scg1    = expected_r2[7];
    endtask

    // Check all status-related outputs against expected state
    task automatic check_status_outputs();
        if (status !== expected_status) begin
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] status mismatch: got %b, expected %b", status, expected_status);
        end
        if (gie !== expected_gie) begin
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] gie mismatch: got %b, expected %b", gie, expected_gie);
        end
        if (cpuoff !== expected_cpuoff) begin
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff mismatch: got %b, expected %b", cpuoff, expected_cpuoff);
        end
        if (oscoff !== expected_oscoff) begin
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] oscoff mismatch: got %b, expected %b", oscoff, expected_oscoff);
        end
        if (scg1 !== expected_scg1) begin
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] scg1 mismatch: got %b, expected %b", scg1, expected_scg1);
        end
    endtask

    // Apply reset and initialize expected state
    task automatic apply_reset();
        puc <= 1'b1;
        @(posedge mclk);
        puc <= 1'b0;
        // After reset, r2 should be 0
        update_expected_r2(16'h0000);
        @(posedge mclk);
        check_status_outputs();
    endtask

    // Write to r2 via reg_dest_wr with inst_dest selecting r2 (bit 2 set)
    task automatic write_r2(input [15:0] value);
        // Set up write to r2
        inst_dest <= 16'h0004;  // one-hot for r2 (bit 2)
        reg_dest_val <= value;
        reg_dest_wr <= 1'b1;
        inst_bw <= 1'b0;  // word operation
        // Disable other writes
        reg_sr_wr <= 1'b0;
        reg_sr_clr <= 1'b0;
        reg_sp_wr <= 1'b0;
        reg_incr <= 1'b0;
        reg_pc_call <= 1'b0;
        alu_stat_wr <= 4'b0000;
        @(posedge mclk);
        reg_dest_wr <= 1'b0;
        update_expected_r2(value);
        @(posedge mclk);
        check_status_outputs();
    endtask

    // Write to r2 via reg_sr_wr (status register write)
    task automatic write_r2_sr_wr(input [15:0] value);
        inst_dest <= 16'h0004;  // r2 selected
        reg_dest_val <= value;
        reg_dest_wr <= 1'b0;
        reg_sr_wr <= 1'b1;
        reg_sr_clr <= 1'b0;
        inst_bw <= 1'b0;
        reg_sp_wr <= 1'b0;
        reg_incr <= 1'b0;
        reg_pc_call <= 1'b0;
        alu_stat_wr <= 4'b0000;
        @(posedge mclk);
        reg_sr_wr <= 1'b0;
        update_expected_r2(value);
        @(posedge mclk);
        check_status_outputs();
    endtask

    // Clear r2 via reg_sr_clr
    task automatic clear_r2();
        inst_dest <= 16'h0004;
        reg_dest_wr <= 1'b0;
        reg_sr_wr <= 1'b0;
        reg_sr_clr <= 1'b1;
        inst_bw <= 1'b0;
        reg_sp_wr <= 1'b0;
        reg_incr <= 1'b0;
        reg_pc_call <= 1'b0;
        alu_stat_wr <= 4'b0000;
        @(posedge mclk);
        reg_sr_clr <= 1'b0;
        update_expected_r2(16'h0000);
        @(posedge mclk);
        check_status_outputs();
    endtask

    // Update r2 via ALU status write (alu_stat_wr)
    task automatic update_r2_alu(input [3:0] new_alu_stat, input [3:0] wr_mask);
        inst_dest <= 16'h0004;
        reg_dest_wr <= 1'b0;
        reg_sr_wr <= 1'b0;
        reg_sr_clr <= 1'b0;
        alu_stat <= new_alu_stat;
        alu_stat_wr <= wr_mask;
        inst_bw <= 1'b0;
        reg_sp_wr <= 1'b0;
        reg_incr <= 1'b0;
        reg_pc_call <= 1'b0;
        @(posedge mclk);
        alu_stat_wr <= 4'b0000;
        // Update expected r2 based on mask
        if (wr_mask[0]) expected_r2[0] = new_alu_stat[0]; // C
        if (wr_mask[1]) expected_r2[1] = new_alu_stat[1]; // Z
        if (wr_mask[2]) expected_r2[2] = new_alu_stat[2]; // N
        if (wr_mask[3]) expected_r2[8] = new_alu_stat[3]; // V (bit 8)
        update_expected_r2(expected_r2);
        @(posedge mclk);
        check_status_outputs();
    endtask

    // Test procedure
    initial begin
        // Initialize all inputs
        mclk = 1'b0;
        puc = 1'b0;
        inst_dest = 16'h0000;
        inst_src = 16'h0000;
        reg_dest_val = 16'h0000;
        reg_dest_wr = 1'b0;
        reg_sr_wr = 1'b0;
        reg_sr_clr = 1'b0;
        reg_sp_wr = 1'b0;
        reg_sp_val = 16'h0000;
        reg_incr = 1'b0;
        reg_pc_call = 1'b0;
        alu_stat = 4'b0000;
        alu_stat_wr = 4'b0000;
        inst_bw = 1'b0;
        pc = 16'h0000;

        // Apply reset
        apply_reset();

        // Test 1: status_flags_output
        // Write various patterns to r2 and verify status output
        $display("Test: status_flags_output");
        write_r2(16'h0107); // V=1 (bit8), N=1 (bit2), Z=1 (bit1), C=1 (bit0)
        write_r2(16'h0000); // all flags clear
        write_r2(16'h0104); // V=1, N=1, Z=0, C=0
        write_r2(16'h0002); // V=0, N=0, Z=1, C=0
        write_r2(16'h0001); // V=0, N=0, Z=0, C=1

        // Test 2: gie_output_set
        $display("Test: gie_output_set");
        write_r2(16'h0008); // GIE bit (bit 3) set
        write_r2(16'h0000); // clear

        // Test 3: cpuoff_output_set
        $display("Test: cpuoff_output_set");
        write_r2(16'h0010); // CPUOFF bit (bit 4) set
        write_r2(16'h0000); // clear

        // Test 4: oscoff_output_set
        $display("Test: oscoff_output_set");
        write_r2(16'h0020); // OSCOFF bit (bit 5) set
        write_r2(16'h0000); // clear

        // Test 5: scg1_output_set
        $display("Test: scg1_output_set");
        write_r2(16'h0080); // SCG1 bit (bit 7) set
        write_r2(16'h0000); // clear

        // Test 6: gie_output_clear
        $display("Test: gie_output_clear");
        write_r2(16'h0008); // set GIE
        write_r2(16'h0000); // clear GIE

        // Test 7: cpuoff_output_clear
        $display("Test: cpuoff_output_clear");
        write_r2(16'h0010); // set CPUOFF
        write_r2(16'h0000); // clear CPUOFF

        // Test 8: oscoff_output_clear
        $display("Test: oscoff_output_clear");
        write_r2(16'h0020); // set OSCOFF
        write_r2(16'h0000); // clear OSCOFF

        // Test 9: scg1_output_clear
        $display("Test: scg1_output_clear");
        write_r2(16'h0080); // set SCG1
        write_r2(16'h0000); // clear SCG1

        // Test 10: cpuoff_immediate_write
        // According to spec: "cpuoff output (bit 4 or combinational next value when r2_wr is active)"
        // This means cpuoff should reflect the value being written immediately (combinationally) when r2 is being written.
        $display("Test: cpuoff_immediate_write");
        // Set up write to r2 with CPUOFF=1
        inst_dest = 16'h0004;
        reg_dest_val = 16'h0010;
        reg_dest_wr = 1'b1;
        inst_bw = 1'b0;
        reg_sr_wr = 1'b0;
        reg_sr_clr = 1'b0;
        reg_sp_wr = 1'b0;
        reg_incr = 1'b0;
        reg_pc_call = 1'b0;
        alu_stat_wr = 4'b0000;
        // Before clock edge, cpuoff should already be 1 (combinational)
        #1; // small delay for combinational logic
        if (cpuoff !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff_immediate_write: cpuoff should be 1 combinationally during write, got %b", cpuoff);
        end
        @(posedge mclk);
        reg_dest_wr <= 1'b0;
        update_expected_r2(16'h0010);
        @(posedge mclk);
        check_status_outputs();

        // Also test with CPUOFF=0 immediate
        inst_dest = 16'h0004;
        reg_dest_val = 16'h0000;
        reg_dest_wr = 1'b1;
        #1;
        if (cpuoff !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff_immediate_write: cpuoff should be 0 combinationally during write, got %b", cpuoff);
        end
        @(posedge mclk);
        reg_dest_wr <= 1'b0;
        update_expected_r2(16'h0000);
        @(posedge mclk);
        check_status_outputs();

        // Additional: test ALU status write updates
        $display("Test: ALU status write updates");
        write_r2(16'h0000); // start with all zeros
        update_r2_alu(4'b1111, 4'b1111); // set all flags
        update_r2_alu(4'b0000, 4'b1111); // clear all flags
        update_r2_alu(4'b1010, 4'b0101); // partial update

        // Test reg_sr_wr path
        $display("Test: reg_sr_wr path");
        write_r2_sr_wr(16'h01FF); // set all bits
        write_r2_sr_wr(16'h0000); // clear

        // Test reg_sr_clr path
        $display("Test: reg_sr_clr path");
        write_r2(16'h01FF); // set all bits
        clear_r2(); // should clear to 0

        $display("PASS: [REQ_STATUS_OUTPUTS]");
        $finish;
    end

endmodule
