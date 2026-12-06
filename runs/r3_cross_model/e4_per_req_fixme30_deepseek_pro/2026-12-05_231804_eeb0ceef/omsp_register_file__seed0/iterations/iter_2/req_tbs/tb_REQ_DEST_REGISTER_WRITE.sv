module tb_REQ_DEST_REGISTER_WRITE;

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
            $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] %s: Expected 0x%04h, got 0x%04h",
                   test_name, expected_val, read_val);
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
                $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] non_selected_register_check: r4 expected 0x0078, got 0x%04h", read_val);
            end
            // r10 should still hold its last value (0x0044 from byte_write_r10)
            read_register(16'h0400, read_val);
            if (read_val !== 16'h0044) begin
                $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] non_selected_register_check: r10 expected 0x0044, got 0x%04h", read_val);
            end
        end

        // All tests passed
        $display("PASS: [REQ_DEST_REGISTER_WRITE]");
        $finish;
    end

endmodule
