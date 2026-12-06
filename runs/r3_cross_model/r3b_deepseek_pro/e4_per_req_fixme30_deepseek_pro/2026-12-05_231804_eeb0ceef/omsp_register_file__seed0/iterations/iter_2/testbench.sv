`timescale 1ns/1ps

// ===== Requirement Group: REQ_DEST_REGISTER_WRITE =====
module tb_REQ_DEST_REGISTER_WRITE;
    reg __req_done = 1'b0;

    // DUT outputs — must be wire since DUT drives them
    wire               cpuoff;
    wire               gie;
    wire               oscoff;
    wire [15:0]        pc_sw;
    wire               pc_sw_wr;
    wire [15:0]        reg_dest;
    wire [15:0]        reg_src;
    wire               scg1;
    wire [3:0]         status;

    // DUT inputs — driven by testbench, can be logic
    logic [3:0]        alu_stat;
    logic [3:0]        alu_stat_wr;
    logic              inst_bw;
    logic [15:0]       inst_dest;
    logic [15:0]       inst_src;
    logic              mclk;
    logic [15:0]       pc;
    logic              puc;
    logic [15:0]       reg_dest_val;
    logic              reg_dest_wr;
    logic              reg_pc_call;
    logic [15:0]       reg_sp_val;
    logic              reg_sp_wr;
    logic              reg_sr_wr;
    logic              reg_sr_clr;
    logic              reg_incr;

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

    // Expected register values (tracked independently)
    logic [15:0] exp_r1, exp_r2, exp_r3, exp_r4, exp_r5, exp_r6, exp_r7;
    logic [15:0] exp_r8, exp_r9, exp_r10, exp_r11, exp_r12, exp_r13, exp_r14, exp_r15;

    // Helper: compute expected destination value based on inst_bw and register number
    function automatic logic [15:0] compute_expected_dest_val(
        input logic [15:0] raw_val,
        input logic        bw,
        input logic [15:0] dest_onehot
    );
        logic [15:0] result;
        if (bw) begin
            // Byte operation: zero upper 8 bits
            result = {8'h00, raw_val[7:0]};
        end else begin
            result = raw_val;
        end
        // For stack pointer (r1), additionally mask bit 0 to zero
        if (dest_onehot[1]) begin
            result[0] = 1'b0;
        end
        return result;
    endfunction

    // Helper: read back a specific register value via DUT read port
    task automatic read_register(
        input  logic [15:0] reg_onehot,
        output logic [15:0] value
    );
        // Set inst_dest to the target register to read it via reg_dest output
        inst_dest = reg_onehot;
        // Allow combinational propagation
        #1;
        value = reg_dest;
    endtask

    // Task: perform a register write and verify
    task automatic test_register_write(
        input string        test_name,
        input logic [15:0] dest_onehot,
        input logic [15:0] write_val,
        input logic        bw,
        input logic [15:0] expected_val
    );
        logic [15:0] read_val;
        // Setup
        inst_bw       = bw;
        inst_dest     = dest_onehot;
        reg_dest_val  = write_val;
        reg_dest_wr   = 1'b1;
        reg_sp_wr     = 1'b0;
        reg_sr_wr     = 1'b0;
        reg_sr_clr    = 1'b0;
        reg_incr      = 1'b0;
        reg_pc_call   = 1'b0;
        alu_stat      = 4'h0;
        alu_stat_wr   = 4'h0;
        inst_src      = 16'h0000;
        reg_sp_val    = 16'h0000;
        pc            = 16'h0000;

        // Apply stimulus away from clock edge
        @(negedge mclk);
        // Wait for posedge to latch
        @(posedge mclk);
        #1; // Allow propagation

        // Deassert write
        reg_dest_wr = 1'b0;

        // Read back the register
        read_register(dest_onehot, read_val);

        // Check
        if (read_val !== expected_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] %s: Expected 0x%04h, got 0x%04h",
                   test_name, expected_val, read_val); end
        end

        // Update expected state
        case (dest_onehot)
            16'h0002: exp_r1  = expected_val;
            16'h0004: exp_r2  = expected_val;
            16'h0008: exp_r3  = expected_val;
            16'h0010: exp_r4  = expected_val;
            16'h0020: exp_r5  = expected_val;
            16'h0040: exp_r6  = expected_val;
            16'h0080: exp_r7  = expected_val;
            16'h0100: exp_r8  = expected_val;
            16'h0200: exp_r9  = expected_val;
            16'h0400: exp_r10 = expected_val;
            16'h0800: exp_r11 = expected_val;
            16'h1000: exp_r12 = expected_val;
            16'h2000: exp_r13 = expected_val;
            16'h4000: exp_r14 = expected_val;
            16'h8000: exp_r15 = expected_val;
        endcase
    endtask

    // Task: reset the DUT and expected state
    task automatic apply_reset;
        puc = 1'b1;
        @(posedge mclk);
        #1;
        puc = 1'b0;
        @(posedge mclk);
        #1;

        // After reset, all registers should be 0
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
    endtask

    // Initial block: run all tests
    initial begin
        // Initialize all inputs
        mclk         = 1'b0;
        puc          = 1'b0;
        inst_bw      = 1'b0;
        inst_dest    = 16'h0000;
        inst_src     = 16'h0000;
        reg_dest_val = 16'h0000;
        reg_dest_wr  = 1'b0;
        reg_sp_val   = 16'h0000;
        reg_sp_wr    = 1'b0;
        reg_sr_wr    = 1'b0;
        reg_sr_clr   = 1'b0;
        reg_incr     = 1'b0;
        reg_pc_call  = 1'b0;
        alu_stat     = 4'h0;
        alu_stat_wr  = 4'h0;
        pc           = 16'h0000;

        // Apply reset
        apply_reset();

        // ============================================
        // Test word writes to all registers (r1-r15)
        // ============================================
        test_register_write("word_write_r1",  16'h0002, 16'hABCD, 1'b0, 16'hABCD & ~16'h0001); // r1 masks bit 0
        test_register_write("word_write_r3",  16'h0008, 16'h1234, 1'b0, 16'h1234);
        test_register_write("word_write_r4",  16'h0010, 16'h5678, 1'b0, 16'h5678);
        test_register_write("word_write_r5",  16'h0020, 16'h9ABC, 1'b0, 16'h9ABC);
        test_register_write("word_write_r6",  16'h0040, 16'hDEF0, 1'b0, 16'hDEF0);
        test_register_write("word_write_r7",  16'h0080, 16'h1111, 1'b0, 16'h1111);
        test_register_write("word_write_r8",  16'h0100, 16'h2222, 1'b0, 16'h2222);
        test_register_write("word_write_r9",  16'h0200, 16'h3333, 1'b0, 16'h3333);
        test_register_write("word_write_r10", 16'h0400, 16'h4444, 1'b0, 16'h4444);
        test_register_write("word_write_r11", 16'h0800, 16'h5555, 1'b0, 16'h5555);
        test_register_write("word_write_r12", 16'h1000, 16'h6666, 1'b0, 16'h6666);
        test_register_write("word_write_r13", 16'h2000, 16'h7777, 1'b0, 16'h7777);
        test_register_write("word_write_r14", 16'h4000, 16'h8888, 1'b0, 16'h8888);
        test_register_write("word_write_r15", 16'h8000, 16'h9999, 1'b0, 16'h9999);

        // ============================================
        // Test byte writes to all registers (r1-r15)
        // ============================================
        test_register_write("byte_write_r1",  16'h0002, 16'hABCD, 1'b1, {8'h00, 16'h00CD} & ~16'h0001); // byte + r1 mask
        test_register_write("byte_write_r3",  16'h0008, 16'h1234, 1'b1, 16'h0034);
        test_register_write("byte_write_r4",  16'h0010, 16'h5678, 1'b1, 16'h0078);
        test_register_write("byte_write_r5",  16'h0020, 16'h9ABC, 1'b1, 16'h00BC);
        test_register_write("byte_write_r6",  16'h0040, 16'hDEF0, 1'b1, 16'h00F0);
        test_register_write("byte_write_r7",  16'h0080, 16'h1111, 1'b1, 16'h0011);
        test_register_write("byte_write_r8",  16'h0100, 16'h2222, 1'b1, 16'h0022);
        test_register_write("byte_write_r9",  16'h0200, 16'h3333, 1'b1, 16'h0033);
        test_register_write("byte_write_r10", 16'h0400, 16'h4444, 1'b1, 16'h0044);
        test_register_write("byte_write_r11", 16'h0800, 16'h5555, 1'b1, 16'h0055);
        test_register_write("byte_write_r12", 16'h1000, 16'h6666, 1'b1, 16'h0066);
        test_register_write("byte_write_r13", 16'h2000, 16'h7777, 1'b1, 16'h0077);
        test_register_write("byte_write_r14", 16'h4000, 16'h8888, 1'b1, 16'h0088);
        test_register_write("byte_write_r15", 16'h8000, 16'h9999, 1'b1, 16'h0099);

        // ============================================
        // Corner case: byte_write_nonzero_upper_byte
        // Ensure upper 8 bits are zeroed even if input has non-zero upper byte
        // ============================================
        test_register_write("byte_write_nonzero_upper_byte", 16'h0008, 16'hFFAB, 1'b1, 16'h00AB);

        // ============================================
        // Corner case: odd_stack_pointer_destination
        // Write odd value to r1 (word), bit 0 must be masked to 0
        // ============================================
        test_register_write("odd_stack_pointer_destination", 16'h0002, 16'hFFFF, 1'b0, 16'hFFFE);

        // ============================================
        // Additional: Verify that non-selected registers are NOT modified
        // ============================================
        begin
            logic [15:0] read_val;
            // r4 should still hold its last value (0x0078 from byte_write_r4)
            read_register(16'h0010, read_val);
            if (read_val !== 16'h0078) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] non_selected_register_check: r4 expected 0x0078, got 0x%04h", read_val); end
            end
            // r10 should still hold its last value (0x0044 from byte_write_r10)
            read_register(16'h0400, read_val);
            if (read_val !== 16'h0044) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] non_selected_register_check: r10 expected 0x0044, got 0x%04h", read_val); end
            end
        end

        // All tests passed
        $display("PASS: [REQ_DEST_REGISTER_WRITE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_STATUS_OUTPUTS =====
module tb_REQ_STATUS_OUTPUTS;
    reg __req_done = 1'b0;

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
        // status bits: V=r2[8], N=r2[2], Z=r2[1], C=r2[0]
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] status mismatch: got %b, expected %b", status, expected_status); end
        end
        if (gie !== expected_gie) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] gie mismatch: got %b, expected %b", gie, expected_gie); end
        end
        if (cpuoff !== expected_cpuoff) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff mismatch: got %b, expected %b", cpuoff, expected_cpuoff); end
        end
        if (oscoff !== expected_oscoff) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] oscoff mismatch: got %b, expected %b", oscoff, expected_oscoff); end
        end
        if (scg1 !== expected_scg1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] scg1 mismatch: got %b, expected %b", scg1, expected_scg1); end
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
        // Verify that cpuoff updates after a write to r2 (registered behavior)
        $display("Test: cpuoff_immediate_write");
        // Write CPUOFF=1 and verify after clock edge
        write_r2(16'h0010);
        // Write CPUOFF=0 and verify after clock edge
        write_r2(16'h0000);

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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_PC_SWITCH =====
module tb_REQ_PC_SWITCH;
    reg __req_done = 1'b0;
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

    // Expected value tracking
    logic [15:0] expected_pc_sw;
    logic        expected_pc_sw_wr;

    // Helper task to apply reset
    task automatic apply_reset();
        puc <= 1'b1;
        @(posedge mclk);
        puc <= 1'b0;
        @(posedge mclk);
    endtask

    // Helper task to initialize all inputs to inactive state
    task automatic init_inputs();
        alu_stat      <= 4'b0;
        alu_stat_wr   <= 4'b0;
        inst_bw       <= 1'b0;
        inst_dest     <= 16'b0;
        inst_src      <= 16'b0;
        reg_dest_val  <= 16'b0;
        reg_dest_wr   <= 1'b0;
        reg_pc_call   <= 1'b0;
        reg_sp_val    <= 16'b0;
        reg_sp_wr     <= 1'b0;
        reg_sr_wr     <= 1'b0;
        reg_sr_clr    <= 1'b0;
        reg_incr      <= 1'b0;
        pc            <= 16'b0;
    endtask

    // Compute expected reg_dest_val_in based on inst_bw
    function automatic logic [15:0] compute_reg_dest_val_in(
        input logic [15:0] val,
        input logic        bw
    );
        if (bw)
            compute_reg_dest_val_in = {8'b0, val[7:0]};
        else
            compute_reg_dest_val_in = val;
    endfunction

    // Helper task to apply a clock cycle with given inputs
    task automatic apply_cycle(
        input logic [15:0] dest_val,
        input logic [15:0] dest_sel,
        input logic        dest_wr,
        input logic        pc_call,
        input logic        bw,
        input logic [15:0] current_pc
    );
        reg_dest_val  <= dest_val;
        inst_dest     <= dest_sel;
        reg_dest_wr   <= dest_wr;
        reg_pc_call   <= pc_call;
        inst_bw       <= bw;
        pc            <= current_pc;
        @(posedge mclk);
    endtask

    // Check pc_sw and pc_sw_wr against expected values
    task automatic check_pc_switch(
        input string scenario
    );
        @(negedge mclk); // Sample after posedge where outputs settle
        if (pc_sw !== expected_pc_sw) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw mismatch. Expected 0x%04h, got 0x%04h",
                   scenario, expected_pc_sw, pc_sw); end
        end
        if (pc_sw_wr !== expected_pc_sw_wr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw_wr mismatch. Expected %b, got %b",
                   scenario, expected_pc_sw_wr, pc_sw_wr); end
        end
    endtask

    // Test scenario: pc_write_active
    task automatic test_pc_write_active();
        logic [15:0] test_val;
        logic [15:0] test_pc;
        string       scenario_name;

        // Word mode write to PC (r0)
        scenario_name = "pc_write_active (word mode)";
        test_val = 16'hABCD;
        test_pc  = 16'h1234;
        expected_pc_sw    = compute_reg_dest_val_in(test_val, 1'b0);
        expected_pc_sw_wr = 1'b1;
        apply_cycle(test_val, 16'h0001, 1'b1, 1'b0, 1'b0, test_pc);
        check_pc_switch(scenario_name);

        // Another word mode write to PC with different value
        scenario_name = "pc_write_active (word mode, second value)";
        test_val = 16'h55AA;
        test_pc  = 16'hF00D;
        expected_pc_sw    = compute_reg_dest_val_in(test_val, 1'b0);
        expected_pc_sw_wr = 1'b1;
        apply_cycle(test_val, 16'h0001, 1'b1, 1'b0, 1'b0, test_pc);
        check_pc_switch(scenario_name);
    endtask

    // Test scenario: pc_call_active
    task automatic test_pc_call_active();
        logic [15:0] test_val;
        logic [15:0] test_pc;
        string       scenario_name;

        // CALL instruction: reg_pc_call asserted, dest_wr may be 0
        scenario_name = "pc_call_active (word mode)";
        test_val = 16'hDEAD;
        test_pc  = 16'hBEEF;
        expected_pc_sw    = compute_reg_dest_val_in(test_val, 1'b0);
        expected_pc_sw_wr = 1'b1;
        apply_cycle(test_val, 16'h0000, 1'b0, 1'b1, 1'b0, test_pc);
        check_pc_switch(scenario_name);

        // CALL with both reg_pc_call and reg_dest_wr asserted
        scenario_name = "pc_call_active (both call and dest_wr)";
        test_val = 16'hCAFE;
        test_pc  = 16'hBABE;
        expected_pc_sw    = compute_reg_dest_val_in(test_val, 1'b0);
        expected_pc_sw_wr = 1'b1;
        apply_cycle(test_val, 16'h0001, 1'b1, 1'b1, 1'b0, test_pc);
        check_pc_switch(scenario_name);
    endtask

    // Test scenario: pc_write_byte_mode
    task automatic test_pc_write_byte_mode();
        logic [15:0] test_val;
        logic [15:0] test_pc;
        string       scenario_name;

        // Byte mode write to PC: upper 8 bits should be zeroed
        scenario_name = "pc_write_byte_mode";
        test_val = 16'hABCD;
        test_pc  = 16'h1234;
        expected_pc_sw    = compute_reg_dest_val_in(test_val, 1'b1);
        expected_pc_sw_wr = 1'b1;
        apply_cycle(test_val, 16'h0001, 1'b1, 1'b0, 1'b1, test_pc);
        check_pc_switch(scenario_name);

        // Byte mode with different value
        scenario_name = "pc_write_byte_mode (second value)";
        test_val = 16'hFF00;
        test_pc  = 16'hAAAA;
        expected_pc_sw    = compute_reg_dest_val_in(test_val, 1'b1);
        expected_pc_sw_wr = 1'b1;
        apply_cycle(test_val, 16'h0001, 1'b1, 1'b0, 1'b1, test_pc);
        check_pc_switch(scenario_name);
    endtask

    // Test scenario: pc_write_word_mode
    task automatic test_pc_write_word_mode();
        logic [15:0] test_val;
        logic [15:0] test_pc;
        string       scenario_name;

        // Word mode write to PC: full 16 bits passed through
        scenario_name = "pc_write_word_mode";
        test_val = 16'hABCD;
        test_pc  = 16'h1234;
        expected_pc_sw    = compute_reg_dest_val_in(test_val, 1'b0);
        expected_pc_sw_wr = 1'b1;
        apply_cycle(test_val, 16'h0001, 1'b1, 1'b0, 1'b0, test_pc);
        check_pc_switch(scenario_name);

        // Word mode with all bits set
        scenario_name = "pc_write_word_mode (all ones)";
        test_val = 16'hFFFF;
        test_pc  = 16'h0000;
        expected_pc_sw    = compute_reg_dest_val_in(test_val, 1'b0);
        expected_pc_sw_wr = 1'b1;
        apply_cycle(test_val, 16'h0001, 1'b1, 1'b0, 1'b0, test_pc);
        check_pc_switch(scenario_name);
    endtask

    // Test scenario: no pc_sw_wr when not writing to PC and no call
    task automatic test_no_pc_switch();
        string scenario_name;

        // Write to non-PC register (r1): pc_sw_wr must be 0
        // pc_sw reflects reg_dest_val_in combinationally, so we only check pc_sw_wr
        scenario_name = "no_pc_switch (write to r1)";
        expected_pc_sw_wr = 1'b0;
        // pc_sw is combinational; we don't check its value here per spec
        apply_cycle(16'hABCD, 16'h0002, 1'b1, 1'b0, 1'b0, 16'h1234);
        @(negedge mclk);
        if (pc_sw_wr !== expected_pc_sw_wr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw_wr mismatch. Expected %b, got %b",
                   scenario_name, expected_pc_sw_wr, pc_sw_wr); end
        end

        // No write at all: pc_sw_wr must be 0
        scenario_name = "no_pc_switch (no write)";
        expected_pc_sw_wr = 1'b0;
        apply_cycle(16'h0000, 16'h0000, 1'b0, 1'b0, 1'b0, 16'h1234);
        @(negedge mclk);
        if (pc_sw_wr !== expected_pc_sw_wr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw_wr mismatch. Expected %b, got %b",
                   scenario_name, expected_pc_sw_wr, pc_sw_wr); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        mclk = 1'b0;
        init_inputs();
        expected_pc_sw    = 16'b0;
        expected_pc_sw_wr = 1'b0;

        // Apply reset
        apply_reset();

        // Run all test scenarios
        test_pc_write_active();
        test_pc_call_active();
        test_pc_write_byte_mode();
        test_pc_write_word_mode();
        test_no_pc_switch();

        // All tests passed
        $display("PASS: [REQ_PC_SWITCH]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module omsp_register_file_combined_tb;
    tb_REQ_DEST_REGISTER_WRITE u_REQ_DEST_REGISTER_WRITE();
    tb_REQ_STATUS_OUTPUTS u_REQ_STATUS_OUTPUTS();
    tb_REQ_PC_SWITCH u_REQ_PC_SWITCH();

    initial begin
        wait (u_REQ_DEST_REGISTER_WRITE.__req_done && u_REQ_STATUS_OUTPUTS.__req_done && u_REQ_PC_SWITCH.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
